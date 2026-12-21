"""The shape we expect from the Frankfurter rates API: our contract with the source.

Every response is checked against this before it is written to disk or loaded.
If the provider renames or drops a field, the run stops here with a clear error,
instead of writing a file that later turns into empty or NULL rows.
"""

from datetime import date

from pydantic import BaseModel, ConfigDict, TypeAdapter, ValidationError

EXPECTED_BASE = "EUR"
EXPECTED_QUOTE = "USD"


class RateRow(BaseModel):
    """One day's rate, as the API sends it."""

    # forbid: an unexpected extra field is also a change to the contract.
    model_config = ConfigDict(extra="forbid")

    date: date
    base: str
    quote: str
    rate: float


_ROWS = TypeAdapter(list[RateRow])


class ContractError(ValueError):
    """The response does not match the contract."""


def validate_rates(payload: bytes | str, where: str) -> list[RateRow]:
    """Parse a raw response and check it against the contract.

    `where` names the month or file, so the error says which one failed.
    """
    try:
        rows = _ROWS.validate_json(payload)
    except ValidationError as err:
        first = err.errors()[0]
        field = ".".join(str(part) for part in first["loc"])
        raise ContractError(
            f"{where}: response does not match the rates contract "
            f"({first['msg']} at {field}). Has the API changed?"
        ) from err

    for row in rows:
        if row.base != EXPECTED_BASE or row.quote != EXPECTED_QUOTE:
            raise ContractError(
                f"{where}: expected {EXPECTED_BASE}->{EXPECTED_QUOTE}, "
                f"got {row.base}->{row.quote} on {row.date}"
            )
    return rows
