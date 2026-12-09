import csv
from pathlib import Path
import matplotlib.pyplot as plt

csv_file = Path("sta_project/sta_comparison.csv")
output_dir = Path("sta_project/graphs")
output_dir.mkdir(exist_ok=True)

with csv_file.open() as file:
    rows = list(csv.DictReader(file))

corners = [row["corner"] for row in rows]

plots = [
    (
        "setup_slack",
        "Worst Setup Slack Across 13 PVT Corners",
        "Worst Setup Slack (ns)",
        "Worst Setup Slack"
    ),
    (
        "hold_slack",
        "Worst Hold Slack Across 13 PVT Corners",
        "Worst Hold Slack (ns)",
        "Worst Hold Slack"
    ),
    (
        "wns",
        "WNS Across 13 PVT Corners",
        "WNS (ns)",
        "Worst Negative Slack"
    ),
    (
        "tns",
        "TNS Across 13 PVT Corners",
        "TNS (ns)",
        "Total Negative Slack"
    ),
]

for metric, title, ylabel, filename in plots:
    reference = [
        float(row[f"reference_{metric}"]) for row in rows
    ]
    custom = [
        float(row[f"custom_{metric}"]) for row in rows
    ]

    plt.figure(figsize=(14, 6))

    plt.plot(
        corners, reference,
        marker="o", label="Reference (10 ns)"
    )

    plt.plot(
        corners, custom,
        marker="s", label="Custom (12.5 ns)"
    )

    plt.axhline(0, linestyle="--", linewidth=1)
    plt.title(title)
    plt.xlabel("PVT Corner")
    plt.ylabel(ylabel)
    plt.xticks(rotation=45, ha="right")
    plt.grid(True, linestyle=":")
    plt.legend()
    plt.tight_layout()

    path = output_dir / f"{metric}_comparison.png"
    plt.savefig(path, dpi=300)
    plt.close()

    print(f"Saved: {path}")

print("\nAll four comparison graphs generated.")
