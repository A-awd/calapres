#!/usr/bin/env python3
"""Checks that the live store still answers what the iPhone app asks for.

Uses Shopify's public Storefront API without a token, exactly like the app.
It creates one empty-handed cart (no customer, no checkout) and never orders.
"""
import json
import re
import sys
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ENDPOINT = "https://unywbe-ub.myshopify.com/api/2026-10/graphql.json"
GIFT_CARD = "gid://shopify/ProductVariant/50447624896768"


def ask(query, variables=None):
    request = urllib.request.Request(
        ENDPOINT,
        data=json.dumps({"query": query, "variables": variables or {}}).encode(),
        headers={"Content-Type": "application/json", "Accept": "application/json"},
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        body = json.load(response)
    if body.get("errors"):
        raise SystemExit("GraphQL errors: " + json.dumps(body["errors"], ensure_ascii=False)[:1500])
    return body["data"]


PRODUCTS = """
query Catalog($after: String) @inContext(country: SA, language: AR) {
  products(first: 20, after: $after) {
    pageInfo { hasNextPage endCursor }
    nodes {
      id handle title vendor productType descriptionHtml availableForSale
      images(first: 5) { nodes { url width height } }
      variants(first: 10) {
        nodes { id title sku availableForSale price { amount currencyCode } compareAtPrice { amount currencyCode } }
      }
    }
  }
}"""

ORDER = """
query Order @inContext(country: SA, language: AR) {
  perfumes: collection(handle: "perfumes") { products(first: 100) { nodes { handle } } }
  burners: collection(handle: "oud-bakhour") { products(first: 100) { nodes { handle } } }
  hair: collection(handle: "hair-body-mists") { products(first: 100) { nodes { handle } } }
}"""

CART = """
mutation Create($lines: [CartLineInput!]!) @inContext(country: SA, language: AR) {
  cartCreate(input: { lines: $lines, buyerIdentity: { countryCode: SA } }) {
    cart { id checkoutUrl totalQuantity cost { totalAmount { amount currencyCode } }
      lines(first: 20) { nodes { id quantity cost { subtotalAmount { amount } } attributes { key value } merchandise { ... on ProductVariant { id title availableForSale product { handle title } } } } } }
    userErrors { field message }
    warnings { code message target }
  }
}"""


def named_pictures():
    """Every store file the app asks for by name, read from the app's own list."""
    domain = Path(__file__).resolve().parent.parent / "Calapres" / "Domain"
    models = (domain / "Product.swift").read_text(encoding="utf-8")
    values = {kind: re.search(rf"enum {kind}: String.*?\n    case ([^\n]+)", models, re.S)[1].split(", ")
              for kind in ("ScentFamily", "BurnerColour")}
    names = set()
    for cases, name in re.findall(r'(?:case ([^:]+): )?file\("([^"]+)"\)', (domain / "StudioMedia.swift").read_text(encoding="utf-8")):
        fills = re.findall(r'"([^"]+)"', cases) or values["ScentFamily" if "family" in name else "BurnerColour"]
        names |= {re.sub(r"\\\([^)]+\)", fill, name) for fill in fills}
    return sorted(names)


def opens(name):
    """A picture somebody renames or deletes in the store would otherwise leave an empty place in the app."""
    request = urllib.request.Request(f"https://calapres.com/cdn/shop/files/{name}", method="HEAD")
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            return name, response.headers.get_content_maintype() == "image", response.headers.get("Content-Length")
    except OSError as error:
        return name, False, error


def main():
    products, after = [], None
    while True:
        page = ask(PRODUCTS, {"after": after})["products"]
        products += page["nodes"]
        if not page["pageInfo"]["hasNextPage"]:
            break
        after = page["pageInfo"]["endCursor"]
    for p in products:
        print(p["handle"], "|", p["title"], "|", p["productType"], "|", len(p["images"]["nodes"]), "images |",
              [(v["title"], v["sku"], v["price"]["amount"], v["price"]["currencyCode"], v["availableForSale"]) for v in p["variants"]["nodes"]])
    assert products, "no products"
    with ThreadPoolExecutor(8) as pool:
        pictures = list(pool.map(opens, named_pictures()))
    for name, found, size in pictures:
        print("picture", name, "opens" if found else "MISSING", size)
    order = ask(ORDER)
    for name, collection in order.items():
        print(name, [n["handle"] for n in collection["products"]["nodes"]] if collection else None)

    burner = next(p for p in products if p["productType"] == "مباخر")
    custom = next(v for v in burner["variants"]["nodes"] if v["sku"].endswith("-DESIGN"))
    created = ask(CART, {"lines": [
        {"merchandiseId": custom["id"], "quantity": 1, "attributes": [
            {"key": "طريقة التخصيص", "value": "نص مكتوب"}, {"key": "نص الحفر", "value": "اختبار"}]},
        {"merchandiseId": GIFT_CARD, "quantity": 1, "attributes": [{"key": "رسالتك", "value": "اختبار"}]},
    ]})["cartCreate"]
    cart = created["cart"] or {}
    # Never print the cart or line ids: they open the cart, and these logs are public.
    print(json.dumps({"errors": created["userErrors"], "warnings": [w["code"] for w in created["warnings"]], "cost": cart.get("cost"),
                      "host": (cart.get("checkoutUrl") or "").split("?")[0].rsplit("/", 1)[0],
                      "lines": [{"title": line["merchandise"]["product"]["title"], "variant": line["merchandise"]["title"],
                                 "quantity": line["quantity"], "attributes": line["attributes"]}
                                for line in (cart.get("lines") or {}).get("nodes", [])]}, ensure_ascii=False, indent=1))
    assert not created["userErrors"], "cart refused"
    assert pictures and all(found for _, found, _ in pictures), "a picture is missing"


if __name__ == "__main__":
    sys.exit(main())
