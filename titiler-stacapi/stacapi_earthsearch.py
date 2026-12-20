"""titiler-stacapi, adapted to Earth Search.

The image's app, with two changes to how it searches Earth Search
(https://earth-search.aws.element84.com/v1):

1. Earth Search ignores the `filter` parameter: it supports the STAC `query`
   extension, not CQL2 filters. A cql2-text filter made of simple comparisons
   joined by AND, such as `eo:cloud_cover<40`, is sent as the equivalent
   `query` instead, in a POST search. Any other filter is passed on unchanged.

2. A few Earth Search items never got COGs: their main assets (red, nir, scl,
   visual, ...) point to JP2 files in the requester-pays bucket
   s3://sentinel-s2-l2a, which this server cannot read. One such item fails
   every mosaic tile it falls under, so items whose main assets are JP2 are
   left out of the mosaic. (Assets named *-jp2 are the JP2 copies every item
   carries, and are not counted.)

Run with gunicorn as `stacapi_earthsearch:app` (MODULE_NAME in the image).
"""

import logging
import re

from titiler.stacapi import backend
from titiler.stacapi.main import app  # noqa: F401

log = logging.getLogger(__name__)

_COMPARISON = re.compile(
    r"^\s*([A-Za-z_][A-Za-z0-9_:.\-]*)\s*(<=|>=|<>|!=|=|<|>)\s*(-?\d+(?:\.\d+)?)\s*$"
)
_QUERY_OPS = {"<": "lt", "<=": "lte", ">": "gt", ">=": "gte", "=": "eq", "<>": "neq", "!=": "neq"}


def cql2_text_to_query(expr):
    """Translate `a<1 AND b>=2` into a STAC query dict; None if it cannot."""
    if not isinstance(expr, str) or not expr.strip():
        return None
    query = {}
    for part in re.split(r"\s+and\s+", expr.strip(), flags=re.IGNORECASE):
        m = _COMPARISON.match(part)
        if not m:
            return None
        prop, op, value = m.groups()
        query.setdefault(prop, {})[_QUERY_OPS[op]] = float(value)
    return query


def has_jp2_main_assets(item):
    """True if a main (non *-jp2) asset of the item is a JP2 file."""
    for key, asset in (item.get("assets") or {}).items():
        if key.endswith("-jp2"):
            continue
        if str(asset.get("href", "")).lower().endswith(".jp2"):
            return True
    return False


class ItemSearch(backend.ItemSearch):
    """pystac-client ItemSearch with the two changes above."""

    def __init__(self, url, *args, **params):
        """Turn a simple cql2-text filter into a query."""
        if params.get("filter_lang", "cql2-text") == "cql2-text":
            query = cql2_text_to_query(params.get("filter"))
            if query is not None:
                params.pop("filter", None)
                params.pop("filter_lang", None)
                params["query"] = query
                params["method"] = "POST"
        super().__init__(url, *args, **params)

    def items_as_dicts(self):
        """Yield the search's items, without those with JP2 main assets."""
        for item in super().items_as_dicts():
            if has_jp2_main_assets(item):
                log.info("skipping item with JP2 assets: %s", item.get("id"))
                continue
            yield item


backend.ItemSearch = ItemSearch
