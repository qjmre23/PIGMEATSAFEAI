from typing import Tuple


def compute_shelf_life(
    label: str,
    confidence: float,
    climate_risk: str,
    transport_risk: str,
) -> Tuple[float, str]:
    base_hours = 48.0 if label == "fresh_meat" else 6.0

    climate_mult = 1.0
    if climate_risk == "HIGH":
        climate_mult = 0.5
    elif climate_risk == "MODERATE":
        climate_mult = 0.75

    transport_mult = 1.0
    if transport_risk == "HIGH":
        transport_mult = 0.6
    elif transport_risk == "MODERATE":
        transport_mult = 0.8

    adjusted = base_hours * climate_mult * transport_mult
    final = adjusted * (0.7 + 0.3 * float(confidence))
    final = max(0.0, min(72.0, final))
    final = round(final, 1)

    if final > 24:
        label_out = "> 24 hours"
    elif final > 12:
        label_out = "12–24 hours"
    elif final > 6:
        label_out = "6–12 hours"
    elif final > 0:
        label_out = "< 6 hours"
    else:
        label_out = "Expired / Unsafe"

    return final, label_out
