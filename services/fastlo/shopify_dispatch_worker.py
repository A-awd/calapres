"""Check Calapres readiness and dispatch eligible orders directly to Fastlo."""

import json
from datetime import datetime, timezone
from decimal import Decimal, InvalidOperation
from pathlib import Path
import sys
from urllib.request import build_opener

from fastlo_testing import NoRedirect, _json_post
from shopify_direct import CalapresShopify, evaluate_route, ship_order


def read_secret(directory, name):
    return (directory / name).read_text(encoding="utf-8-sig").strip()


def approved_rates(fastlo_key, limits):
    answer = _json_post(build_opener(NoRedirect()), "prices_shipment",
                        {"request": {"delivery": 1, "shipping": 1}}, fastlo_key)
    if str(answer.get("status_code")) != "200":
        return False
    try:
        for service in ("delivery", "shipping"):
            amount = Decimal(str(answer["output"][service]))
            if not amount.is_finite() or not 0 <= amount <= Decimal(limits[service]):
                return False
    except (KeyError, TypeError, InvalidOperation):
        return False
    return True


def sweep(shopify, key, directory, settings, spl_key=None):
    checked = []
    permitted = None
    onwan = settings.get("onwan_free")
    for order_id in shopify.ready_order_ids():
        status, _ = evaluate_route(shopify.read(order_id), exclusive_fastlo=True)
        if status["review_reasons"]:
            checked.append(dict(status, outcome="held"))
            continue
        if onwan is None and not spl_key:
            checked.append(dict(status, outcome="held", review_reasons=["spl_key_missing"]))
            continue
        if permitted is None:
            permitted = approved_rates(key, settings["approved_rate_limits_sar"])
        if not permitted:
            checked.append(dict(status, outcome="rate_outside_approval"))
            continue
        try:
            result = ship_order(shopify, order_id, key, directory, exclusive_fastlo=True,
                                spl_key=spl_key, onwan=onwan)
        except (OSError, RuntimeError, ValueError) as exc:
            result = {"outcome": "check_shipment_receipt", "failure_type": type(exc).__name__}
        checked.append({"order": status["order"], **result})
    return checked


def main():
    root = Path(sys.argv[1])
    observed = {"time": datetime.now(timezone.utc).isoformat()}
    try:
        settings = json.loads((root / "settings.json").read_text())
        secret_path = root / "credentials"
        shopify = CalapresShopify(read_secret(secret_path, "shopify-client"),
                                   read_secret(secret_path, "shopify-secret"))
        key = read_secret(secret_path, "fastlo-key")
        if not settings["dispatch_enabled"]:
            observed["state"] = "paused"
        else:
            spl_key = read_secret(secret_path, "spl-key") if (secret_path / "spl-key").is_file() else None
            observed["spl_configured"] = bool(spl_key)
            observed["verification_mode"] = ("onwan_free" if settings.get("onwan_free") is not None
                                             else "spl_direct")
            observed["orders"] = sweep(shopify, key, root / "shipments", settings, spl_key=spl_key)
            observed["state"] = "connected"
    except (OSError, RuntimeError, ValueError, KeyError) as exc:
        observed.update(state="error", failure_type=type(exc).__name__)
    status = root / "status.json"
    pending = status.with_suffix(".tmp")
    pending.write_text(json.dumps(observed, ensure_ascii=False, indent=2) + "\n")
    pending.replace(status)
    if observed["state"] == "error":
        sys.exit(1)


if __name__ == "__main__":
    main()
