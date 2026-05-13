def compute_decision(
    label: str,
    confidence: float,
    climate_risk: str,
    transport_risk: str,
    supplier_risk: str,
    shelf_life_hours: float,
) -> str:
    # Automatic REJECT conditions
    if label == "adulterated" and confidence >= 0.85:
        return "REJECT"
    if shelf_life_hours <= 0:
        return "REJECT"
    if climate_risk == "HIGH" and transport_risk == "HIGH":
        return "REJECT"
    if supplier_risk == "HIGH" and label == "adulterated":
        return "REJECT"

    # HOLD conditions
    if label == "adulterated" and confidence < 0.85:
        return "HOLD"
    if climate_risk == "HIGH" or transport_risk == "HIGH":
        return "HOLD"
    if supplier_risk == "HIGH" and label == "fresh_meat":
        return "HOLD"
    if shelf_life_hours < 6:
        return "HOLD"
    if climate_risk == "MODERATE" and transport_risk == "MODERATE":
        return "HOLD"

    return "SELL"
