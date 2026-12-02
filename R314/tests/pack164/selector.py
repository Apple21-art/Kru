"""Catalog-aware selectors for native loader observers and historical controls."""
from pathlib import Path


def selector(folder, ident):
    catalog_id = Path(folder) / "CATALOG-ID"
    if catalog_id.is_file():
        return catalog_id.read_text().strip() + ":" + str(ident)
    return str(ident)
