"""WSGI handler for the signed Shopify proxy. No browser-facing SPL credentials."""
import hashlib
import hmac
import ipaddress
import json
from pathlib import Path
import re
from time import time
from urllib.parse import parse_qs
from http import HTTPStatus

from shopify_direct import SHOP, limited_lookup, _digits

ROOT = Path.home() / "Library/Application Support/Calapres Fastlo"
PREFIX = "/apps/calapres-address"


def authenticated(query, secret):
    params = parse_qs(query, keep_blank_values=True, max_num_fields=24, strict_parsing=True)
    signatures = params.pop('signature', [])
    ts = params.get('timestamp', [])
    if (not secret or len(signatures) != 1 or not re.fullmatch('[0-9a-f]{64}', signatures[0])
            or params.get('shop') != [SHOP] or params.get('path_prefix') != [PREFIX]
            or len(ts) != 1 or not re.fullmatch('[0-9]{10}', ts[0])
            or abs(int(ts[0]) - time()) > 90):
        return False
    canonical = ''.join(sorted(k + '=' + ','.join(v) for k, v in params.items()))
    expected = hmac.digest(secret.encode(), canonical.encode(), 'sha256').hex()
    return hmac.compare_digest(signatures[0], expected)


def handle(env, root):
    if env.get('PATH_INFO') != '/proxy/lookup' or env.get('REQUEST_METHOD') != 'POST':
        return 405, {'error': 'method'}
    if env.get('CONTENT_TYPE', '').split(';')[0] != 'application/json':
        return 415, {'error': 'type'}
    length = int(env.get('CONTENT_LENGTH') or 0)
    if length <= 0 or length > 128 or len(env.get('QUERY_STRING', '')) > 2000:
        return 400, {'error': 'invalid'}
    secret = (root / 'credentials' / 'proxy-secret').read_text(encoding='utf-8-sig').strip()
    if not authenticated(env['QUERY_STRING'], secret):
        return 403, {'error': 'unauthorized'}
    payload = json.loads(env['wsgi.input'].read(length))
    code = payload.get('code') if isinstance(payload, dict) else None
    if not isinstance(code, str) or not re.fullmatch('[A-Z]{4}[0-9]{4}', code) or len(payload) != 1:
        return 400, {'error': 'invalid'}
    # Fronting HTTPS server must preserve Shopify's forwarded client IP.
    ip = ipaddress.ip_address(env.get('HTTP_X_FORWARDED_FOR', '').split(',')[0].strip())
    visitor = hmac.digest(secret.encode(), ('lookup:' + str(ip)).encode(), 'sha256').hex()
    key = (root / 'credentials' / 'spl-key').read_text(encoding='utf-8-sig').strip()
    if not key:
        return 503, {'error': 'offline'}
    directory = root / 'shipments'
    directory.mkdir(mode=0o700, exist_ok=True)
    address = {}
    result = limited_lookup(directory, code, key, validated=address, visitor=visitor)
    if result == 'spl_address_not_found':
        return 404, {'error': 'missing'}
    if result in ('spl_rate_limited', 'spl_cooldown'):
        return 429, {'error': 'busy'}
    if result != 'spl_verified':
        return 503, {'error': 'offline'}
    street, district, city = (address.get(k) for k in ('Street', 'District', 'City'))
    zipcode = _digits(address.get('PostCode'))
    if (not all(isinstance(v, str) and v.strip() and len(v) < 120 for v in (street, district, city))
            or not re.fullmatch('[0-9]{5}', zipcode)):
        return 503, {'error': 'incomplete'}
    line = f'{code[-4:]} {street.strip()}، {district.strip()}'
    return 200, dict(code=code, address1=line, city=city.strip(), zip=zipcode)


def application(environ, start_response):
    try:
        status, data = handle(environ, ROOT)
    except (OSError, ValueError, KeyError, TypeError, OverflowError):
        status, data = 503, {'error': 'offline'}
    body = json.dumps(data, ensure_ascii=False).encode()
    start_response(str(status) + ' ' + HTTPStatus(status).phrase, [
        ('Content-Type', 'application/json; charset=utf-8'), ('Cache-Control', 'private, no-store'),
        ('Content-Length', str(len(body))), ('X-Content-Type-Options', 'nosniff')])
    return [body]
