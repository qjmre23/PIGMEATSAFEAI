from typing import Optional, Tuple


def compute_transport_risk(
    transport_hours: Optional[float],
    transport_cooling: bool,
    transport_type: str,
) -> Tuple[str, str]:
    """
    Returns (transport_risk, transport_risk_note).
    """
    if transport_hours is None:
        return "UNKNOWN", "Transport duration not provided; transport risk cannot be estimated."

    hours = float(transport_hours)
    cooling = bool(transport_cooling)

    if (not cooling) and hours > 3:
        return (
            "HIGH",
            "No cooling used for more than 3 hours; risk of rapid spoilage during transport is high.",
        )
    if (not cooling) and hours > 1:
        return (
            "MODERATE",
            "No cooling used for more than 1 hour; spoilage risk during transport is moderately elevated.",
        )
    if cooling and hours > 6:
        return (
            "MODERATE",
            "Cooling was used, but the transport duration was long; maintain cold chain and verify temperature on arrival.",
        )
    return (
        "LOW",
        f"Transport conditions appear acceptable (type: {transport_type or 'Unknown'}).",
    )
