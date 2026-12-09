import csv
import re
from pathlib import Path

ROOT = Path("sta_project")

corners = [
    "tt_025C_1v80",
    "ff_100C_1v65",
    "ff_100C_1v95",
    "ff_n40C_1v56",
    "ff_n40C_1v65",
    "ff_n40C_1v76",
    "ss_100C_1v40",
    "ss_100C_1v60",
    "ss_n40C_1v28",
    "ss_n40C_1v35",
    "ss_n40C_1v40",
    "ss_n40C_1v44",
    "ss_n40C_1v76",
]

metrics = {
    "setup_slack": "setup_slack",
    "hold_slack": "hold_slack",
    "wns": "wns",
    "tns": "tns",
}

def read_value(path):
    if not path.exists():
        raise FileNotFoundError(f"Missing report: {path}")

    content = path.read_text()
    numbers = re.findall(r"[-+]?\d+(?:\.\d+)?", content)

    if not numbers:
        raise ValueError(f"No numeric value found in {path}")

    return float(numbers[-1])

output = ROOT / "sta_comparison.csv"

with output.open("w", newline="") as file:
    writer = csv.writer(file)

    writer.writerow([
        "corner",
        "reference_setup_slack",
        "custom_setup_slack",
        "reference_hold_slack",
        "custom_hold_slack",
        "reference_wns",
        "custom_wns",
        "reference_tns",
        "custom_tns",
    ])

    for corner in corners:
        row = [corner]

        for mode in ("reference", "custom"):
            for metric in metrics:
                report = (
                    ROOT / mode / "reports" /
                    f"{corner}_{metrics[metric]}.txt"
                )
                value = read_value(report)

                if mode == "reference":
                    row.append(value)
                else:
                    # Store custom values separately below.
                    pass

        # Arrange columns in reference/custom pairs.
        values = {}
        for metric in metrics:
            for mode in ("reference", "custom"):
                report = (
                    ROOT / mode / "reports" /
                    f"{corner}_{metrics[metric]}.txt"
                )
                values[(mode, metric)] = read_value(report)

        writer.writerow([
            corner,
            values[("reference", "setup_slack")],
            values[("custom", "setup_slack")],
            values[("reference", "hold_slack")],
            values[("custom", "hold_slack")],
            values[("reference", "wns")],
            values[("custom", "wns")],
            values[("reference", "tns")],
            values[("custom", "tns")],
        ])

print(f"Successfully extracted results for {len(corners)} corners.")
print(f"CSV saved to: {output}")
