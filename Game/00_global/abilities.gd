extends RefCounted
const IDS=["dash", "double_jump", "morph_roll", "dash_upgrade"]
const DATA={
  "dash": {
    "title": "Investida das Cinzas",
    "story": "Uma antiga técnica dos cavaleiros da Vigília. Mesmo após a queda da Ordem, seu ímpeto permanece vivo entre as cinzas.",
    "use": "Avance rapidamente no chão ou no ar para superar obstáculos.",
    "action": "dash"
  },
  "double_jump": {
    "title": "Asas do Lamento",
    "story": "O lamento daqueles que caíram ainda ressoa, sustentando o cavaleiro por mais um instante antes de entregá-lo à terra.",
    "use": "Salte outra vez no ar para alcançar plataformas mais altas.",
    "action": "jump"
  },
  "morph_roll": {
    "title": "Metamorfose das Cinzas",
    "story": "Nem mesmo a forma do corpo permaneceu intacta diante da maldição. O cavaleiro agora molda aquilo que outrora condenou seus semelhantes.",
    "use": "Assuma a forma de esfera para passar por frestas. Mova-se e salte. Use o mesmo comando para voltar.",
    "action": "morph_roll"
  },
  "dash_upgrade": {
    "title": "Travessia do Eclipse",
    "story": "O poder que outrora serviu à ruína do reino agora obedece à vontade do cavaleiro. Nem mesmo as sombras podem conter seu juramento.",
    "use": "Aprimora a Investida das Cinzas. Atravesse inimigos e barreiras de luz carmesim.",
    "action": "dash"
  }
}
static func hint(id:String)->String:
	var keys=str(Preferences.key_name(DATA[id].action))
	match id:
		"morph_roll":return keys+"  •  Transformar ou voltar     "+Preferences.key_name("jump")+"  •  Saltar"
		"double_jump":return keys+"  •  No ar"
		"dash_upgrade":return keys+"  •  Atravessar os raios"
	return keys+"  •  No chão ou no ar"
