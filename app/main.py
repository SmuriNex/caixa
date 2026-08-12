from contextlib import asynccontextmanager
from datetime import date, datetime
from pathlib import Path

from fastapi import Depends, FastAPI, Form, Request
from fastapi.responses import HTMLResponse, RedirectResponse
from fastapi.staticfiles import StaticFiles
from fastapi.templating import Jinja2Templates
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from app.database import Base, ROOT, engine, get_db
from app.finance import brl, calculate_balance, parse_money
from app.models import Movement

ENTRY_CATEGORIES = {
    "pix": "Pix",
    "credito": "Crédito",
    "debito": "Débito",
    "dinheiro": "Dinheiro",
    "investimento": "Investimento",
}
EXIT_CATEGORIES = {
    "salario": "Salário",
    "despesas": "Despesas",
    "contas": "Contas",
    "investimentos": "Investimentos",
    "marketing": "Marketing",
}


@asynccontextmanager
async def lifespan(_):
    Base.metadata.create_all(engine)
    yield


app = FastAPI(title="NIL LAV Caixa", docs_url=None, redoc_url=None, lifespan=lifespan)
app.mount("/static", StaticFiles(directory=ROOT / "app" / "static"), name="static")
app.mount("/logo", StaticFiles(directory=ROOT / "logo"), name="logo")
templates = Jinja2Templates(directory=ROOT / "app" / "templates")
templates.env.filters["brl"] = brl


def render(request: Request, name: str, **context):
    return templates.TemplateResponse(request=request, name=name, context={"request": request, **context})


def redirect(path: str):
    return RedirectResponse(path, status_code=303)


def month_interval(month: str | None):
    try:
        start = datetime.strptime(month or "", "%Y-%m").date().replace(day=1)
    except ValueError:
        start = date.today().replace(day=1)
    end = date(start.year + 1, 1, 1) if start.month == 12 else date(start.year, start.month + 1, 1)
    return start, end


@app.get("/", response_class=HTMLResponse)
def dashboard(request: Request, month: str = "", db: Session = Depends(get_db)):
    start, end = month_interval(month)
    movements = db.scalars(select(Movement).where(Movement.movement_date >= start, Movement.movement_date < end).order_by(Movement.movement_date.desc(), Movement.id.desc())).all()
    totals = calculate_balance(movements)
    latest = movements[:8]
    category_totals = {}
    for item in movements:
        key = f"{item.kind}:{item.category}"
        category_totals[key] = category_totals.get(key, 0) + item.amount
    return render(request, "dashboard.html", totals=totals, latest=latest, category_totals=category_totals, month=start.strftime("%Y-%m"), entry_categories=ENTRY_CATEGORIES, exit_categories=EXIT_CATEGORIES)


@app.get("/novo", response_class=HTMLResponse)
def new_movement(request: Request):
    return render(request, "form.html", today=date.today(), entry_categories=ENTRY_CATEGORIES, exit_categories=EXIT_CATEGORIES, error=None, values={})


@app.post("/novo", response_class=HTMLResponse)
def create_movement(request: Request, movement_date: date = Form(), kind: str = Form(), category: str = Form(), description: str = Form(), amount: str = Form(), reference: str = Form(""), db: Session = Depends(get_db)):
    values = {"movement_date": movement_date, "kind": kind, "category": category, "description": description, "amount": amount, "reference": reference}
    allowed = ENTRY_CATEGORIES if kind == "entrada" else EXIT_CATEGORIES if kind == "saida" else {}
    try:
        if category not in allowed:
            raise ValueError("Escolha uma categoria válida para o tipo selecionado.")
        if not description.strip():
            raise ValueError("Informe a descrição do lançamento.")
        movement = Movement(movement_date=movement_date, kind=kind, category=category, description=description.strip(), reference=reference.strip() or None, amount=parse_money(amount))
        db.add(movement)
        db.commit()
        return redirect(f"/?month={movement_date:%Y-%m}")
    except ValueError as error:
        db.rollback()
        return render(request, "form.html", today=date.today(), entry_categories=ENTRY_CATEGORIES, exit_categories=EXIT_CATEGORIES, error=str(error), values=values)


@app.get("/historico", response_class=HTMLResponse)
def history(request: Request, month: str = "", q: str = "", kind: str = "", db: Session = Depends(get_db)):
    start, end = month_interval(month)
    query = select(Movement).where(Movement.movement_date >= start, Movement.movement_date < end)
    if kind in {"entrada", "saida"}:
        query = query.where(Movement.kind == kind)
    search = q.strip()
    if search:
        pattern = f"%{search}%"
        query = query.where(or_(Movement.description.ilike(pattern), Movement.reference.ilike(pattern)))
    movements = db.scalars(query.order_by(Movement.movement_date.desc(), Movement.id.desc())).all()
    return render(request, "history.html", movements=movements, totals=calculate_balance(movements), month=start.strftime("%Y-%m"), search=search, kind=kind, categories={**ENTRY_CATEGORIES, **EXIT_CATEGORIES})


@app.post("/lancamentos/{movement_id}/excluir")
def delete_movement(movement_id: int, db: Session = Depends(get_db)):
    movement = db.get(Movement, movement_id)
    month = movement.movement_date.strftime("%Y-%m") if movement else date.today().strftime("%Y-%m")
    if movement:
        db.delete(movement)
        db.commit()
    return redirect(f"/historico?month={month}")

