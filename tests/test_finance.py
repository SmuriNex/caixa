from decimal import Decimal
from types import SimpleNamespace

import pytest

from app.finance import brl, calculate_balance, parse_money


def movement(kind, amount):
    return SimpleNamespace(kind=kind, amount=Decimal(amount))


def test_parse_money_in_brazilian_format():
    assert parse_money("1.250,50") == Decimal("1250.50")


def test_money_cannot_be_zero_or_negative():
    with pytest.raises(ValueError):
        parse_money("0")
    with pytest.raises(ValueError):
        parse_money("-1")


def test_positive_balance():
    totals = calculate_balance([movement("entrada", "500"), movement("saida", "120")])
    assert totals == {"entries": Decimal("500"), "exits": Decimal("120"), "balance": Decimal("380")}


def test_negative_balance():
    totals = calculate_balance([movement("entrada", "100"), movement("saida", "250")])
    assert totals["balance"] == Decimal("-150")


def test_brl_format():
    assert brl(Decimal("1250.5")) == "R$ 1.250,50"

