from decimal import Decimal, InvalidOperation, ROUND_HALF_UP

CENT = Decimal("0.01")


def parse_money(value: str | Decimal) -> Decimal:
    if isinstance(value, Decimal):
        number = value
    else:
        text = str(value).replace("R$", "").strip()
        normalized = text.replace(".", "").replace(",", ".") if "," in text else text
        try:
            number = Decimal(normalized)
        except InvalidOperation as exc:
            raise ValueError("Informe um valor válido.") from exc
    if number <= 0:
        raise ValueError("O valor deve ser maior que zero.")
    return number.quantize(CENT, rounding=ROUND_HALF_UP)


def brl(value: Decimal | int) -> str:
    number = Decimal(value or 0).quantize(CENT)
    formatted = f"{number:,.2f}".replace(",", "X").replace(".", ",").replace("X", ".")
    return f"R$ {formatted}"


def calculate_balance(movements) -> dict[str, Decimal]:
    entries = sum((Decimal(item.amount) for item in movements if item.kind == "entrada"), Decimal("0"))
    exits = sum((Decimal(item.amount) for item in movements if item.kind == "saida"), Decimal("0"))
    return {"entries": entries, "exits": exits, "balance": entries - exits}

