--!strict
-- Strings/Formats : gabarits neutres (sans mot traduisible) composés par l'UI : chrono, score, libellés de
-- touches. Tout mot affiché vient de Strings (strings.md) ; ce module ne contient que ponctuation et symboles.

return table.freeze({
	Timer = "%02d:%02d", -- « 01:12 »
	ScoreLine = "{a} – {b} · {time}", -- §3.9 RoundInfo « 1 – 0 · 01:12 »
	KeyTag = "[{key}]", -- §3.9 Slot.Key « [R] »
	Separator = " · ",
	FeedLine = "{killer} ⚔ {victim}", -- §3.9 KillFeed « A ⚔ B »
	NumberLine = "{n}",
	Fraction = "{cur} / {max}", -- §3.9 HealthText « 72 / 100 »
	Stars = "★",
	NewLine = "\n",
	Prefix = "{a} {b}",
	Minus = "−", -- §3.5 curseur
	Plus = "+",
	Previous = "<", -- §3.5 choix
	Next = ">",
	Check = "✓", -- §3.6 avantages
	Price = "R$ {n}", -- §3.6 : `{price}` = « R$ » .. PriceInRobux (RG-NAV-08 : jamais en dur dans strings.md)
	Air = "▲", -- §3.9.1 marqueur « sol » du dash aérien utilisé
	KeyNames = table.freeze({ -- touches PC (CdCF 10.0.2) ; le dash suit settings.dashKey
		Heavy = "R",
		Ability1 = "1",
		Ability2 = "2",
		Ability3 = "3",
		Ability4 = "4",
		Ultimate = "G",
	}),
})
