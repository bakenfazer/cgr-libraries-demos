"""Takes a small order list through eight popular libraries and prints a
report. The output is the same whichever index the packages came from."""

import logging
import threading

import attrs
import click
import requests
from dateutil import parser as dateparser
from flask import Flask, jsonify
from jinja2 import Template
from packaging.version import Version
from rich.console import Console
from rich.table import Table
from werkzeug.serving import make_server


# attrs: the data model
@attrs.frozen
class Order:
    item: str
    qty: int
    placed: str
    version: str


ORDERS = [
    Order("widget", 3, "Jan 5 2026", "1.2.0"),
    Order("gadget", 1, "Feb 14 2026", "2.0.0rc1"),
    Order("widget", 2, "Mar 1 2026", "1.10.0"),
    Order("gizmo", 5, "Mar 20 2026", "0.9.1"),
]


def summarize():
    units = {}
    for order in ORDERS:
        units[order.item] = units.get(order.item, 0) + order.qty
    # python-dateutil: parse free-form dates
    dates = [dateparser.parse(o.placed) for o in ORDERS]
    # packaging: compare versions properly (1.10.0 > 1.2.0)
    newest = max(ORDERS, key=lambda o: Version(o.version))
    return {
        "units": units,
        "orders": len(ORDERS),
        "span_days": (max(dates) - min(dates)).days,
        "newest_version": newest.version,
    }


# click: command-line options
@click.command()
@click.option("--color/--no-color", default=True, help="Coloured output.")
def main(color):
    # flask: serve the summary on a local port
    logging.getLogger("werkzeug").setLevel(logging.ERROR)
    app = Flask(__name__)
    app.add_url_rule("/summary", view_func=lambda: jsonify(summarize()))
    server = make_server("127.0.0.1", 0, app)
    threading.Thread(target=server.serve_forever, daemon=True).start()

    # requests: fetch it back
    data = requests.get(f"http://127.0.0.1:{server.server_port}/summary", timeout=5).json()
    server.shutdown()

    # rich: a table in the terminal
    table = Table(title="Order report")
    table.add_column("Item")
    table.add_column("Units", justify="right", style="green")
    for item, qty in sorted(data["units"].items()):
        table.add_row(item.capitalize(), str(qty))
    console = Console(no_color=not color, width=60)
    console.print(table)

    # jinja2: a templated closing line
    console.print(
        Template(
            "{{ orders }} orders over {{ span_days }} days, newest version {{ newest_version }}"
        ).render(**data)
    )


if __name__ == "__main__":
    main()
