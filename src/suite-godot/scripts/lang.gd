# VPA64 Suite (C) 2026 by Steffen Frey.
# This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
# If a copy of the MPL was not distributed with this file, You can obtain one at
# https://mozilla.org/MPL/2.0/.
extends Node
## German / English.  Every visible text is written as L.t("deutsch", "english").
## The language comes from VPA64SUITE.INI ([Global] Language=DE|EN).

signal changed

var lang: String = "DE"

func t(de: String, en: String) -> String:
	return en if lang == "EN" else de

func is_en() -> bool:
	return lang == "EN"

func set_lang(l: String) -> void:
	l = l.to_upper()
	if l != "EN":
		l = "DE"
	if l != lang:
		lang = l
		changed.emit()
