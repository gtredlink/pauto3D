#!/usr/bin/env python3
"""formule_ht.py FICHIER… : met la mise en garde haute tension à la formule vérifiée sur la brochure INRS ED 6313 (audit du 2026-12-25).
Agit sur les manifestes et sur les générateurs de formes ; ne change rien si la formule est déjà bonne."""
import sys
ANCIEN = "(B1L ou B2L selon NF C18-550, B1VL ou B2VL en voisinage renforcé ; consignation par un BCL)"
NOUVEAU = "(B1L ou B2L selon NF C18-550, B1VL ou B2VL en voisinage renforcé ; consignation par un BCL)"
for f in sys.argv[1:]:
    t = open(f).read(); n = t.count(ANCIEN)
    if n: open(f, "w").write(t.replace(ANCIEN, NOUVEAU)); print(f, n)
