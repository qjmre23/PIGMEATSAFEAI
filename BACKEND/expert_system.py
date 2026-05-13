from typing import Any, Dict, List


def generate_findings(label: str, confidence: float) -> List[Dict[str, Any]]:
    """
    Minimal rule-based expert system findings.
    Kept intentionally conservative and factual; also serves as fallback if LLM is unavailable.

    Output schema:
      { "rule": str, "severity": "INFO"|"WARNING"|"CRITICAL", "implication": str }
    """
    findings: List[Dict[str, Any]] = []

    if label == "fresh_meat":
        findings.append(
            {
                "rule": "IF label == fresh_meat THEN fresh handling advice",
                "severity": "INFO",
                "implication": "Classification is consistent with fresh pork. Keep chilled (0–4°C) and avoid prolonged exposure at room temperature.",
            }
        )
        if confidence < 0.7:
            findings.append(
                {
                    "rule": "IF confidence < 0.70 THEN require visual verification",
                    "severity": "WARNING",
                    "implication": "Confidence is low; verify with additional checks (odor, surface slime, discoloration) before selling.",
                }
            )
    else:
        findings.append(
            {
                "rule": "IF label == adulterated THEN do not sell immediately",
                "severity": "CRITICAL",
                "implication": "Classification indicates potential spoilage/adulteration. Hold the product for inspection; reject if odor, slime, or discoloration is present.",
            }
        )
        if confidence < 0.85:
            findings.append(
                {
                    "rule": "IF label == adulterated AND confidence < 0.85 THEN hold for review",
                    "severity": "WARNING",
                    "implication": "Result suggests risk but is not fully certain; conduct a secondary inspection before final action.",
                }
            )

    return findings

