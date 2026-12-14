class_name PetLines
extends RefCounted
## Hayvanın tepkisine göre ekranda gösterilen kısa cümleler. Hayvan konuşmaz; sesi ve hâli yazılır.


static func pet_line(pet: Dictionary, result: String) -> String:
	var def: Dictionary = PetSim.species_def(str(pet.get("species", "")))
	var nm: String = str(pet.get("name", ""))
	match result:
		"happy", "accepted":
			return UiStyle.pick(def.get("sounds", ["..."]))
		"annoyed":
			return "%s  (%s yeterince sevildi)" % [str(def.get("annoyed", "...")), nm]
		"shy":
			return "%s biraz çekingen. Zamanla alışacak." % nm
		"sleeping":
			return "Şşş... %s uyuyor." % nm
		"tired":
			return "%s çok yorgun, sonra oynasın." % nm
		"refused":
			return "%s şu an istemiyor." % nm
		"fed_accepted":
			return "Nyam nyam! " + UiStyle.pick(def.get("sounds", [""]))
		"fed_full":
			return "%s tok, şimdi istemiyor." % nm
		"fed_wrong_food":
			return "%s bunu yemiyor." % nm
		"fed_empty":
			return "Mama kalmamış. Marketten alabilirsin."
		"fed_sleeping":
			return "Şşş... %s uyuyor." % nm
	return ""
