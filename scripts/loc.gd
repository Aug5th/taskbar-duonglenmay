extends RefCounted
## In-game text by language. All text lives in localization/localization.xlsx: the first column is
## Text_ID, each following column is a language (EN, VI...). To add a language, just add a column to that file;
## the game detects the new column and adds a button for it in Settings.
## In code: Loc.t("TEXT_ID"), then % [...] as with a normal string. The data tables (data.gd, skills.gd,
## alchemy.gd) only store Text_IDs; wherever text is shown, call Loc.t.

const PATH := "res://localization/localization.xlsx"
## Default language, also used to fill cells left empty in other languages.
const DEFAULT := "VI"
## The row holding a language's name in that language itself, shown on the selection button.
const NAME_ID := "LANGUAGE_NAME"

static var lang := DEFAULT
## {language: {Text_ID: text}}, in the file's column order.
static var _tables: Dictionary = {}
static var _loaded := false


## The text of a Text_ID. An unknown ID is returned as is, so missing entries are easy to spot.
static func t(id: String) -> String:
	_load()
	var text: String = _tables.get(lang, {}).get(id, "")
	if text == "":
		text = _tables.get(DEFAULT, {}).get(id, "")
	return text if text != "" else id


static func languages() -> Array:
	_load()
	return _tables.keys()


## Language name to show on the button, for example "English".
static func language_name(code: String) -> String:
	_load()
	return _tables.get(code, {}).get(NAME_ID, code)


## Change the language. A code not in the file falls back to the default language. Returns the code in use.
static func use(code: String) -> String:
	_load()
	lang = code if _tables.has(code) else DEFAULT
	return lang


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_tables = parse(PATH)
	if _tables.is_empty():
		push_error("Localization file cannot be read: %s" % PATH)


## Read the first worksheet of an .xlsx file into {language: {Text_ID: text}}.
static func parse(path: String) -> Dictionary:
	var zip := ZIPReader.new()
	if zip.open(path) != OK:
		return {}
	var shared := _shared_strings(zip)
	var result := {}
	var columns := {}
	for row: Dictionary in _rows(zip, shared):
		if columns.is_empty():
			for column: String in row:
				if column != "A" and str(row[column]).strip_edges() != "":
					columns[column] = str(row[column]).strip_edges()
					result[columns[column]] = {}
			continue
		var id := str(row.get("A", "")).strip_edges()
		if id == "":
			continue
		for column: String in columns:
			if str(row.get(column, "")) != "":
				result[columns[column]][id] = row[column]
	zip.close()
	return result


static func _shared_strings(zip: ZIPReader) -> Array[String]:
	var result: Array[String] = []
	if not zip.file_exists("xl/sharedStrings.xml"):
		return result
	var xml := XMLParser.new()
	xml.open_buffer(zip.read_file("xl/sharedStrings.xml"))
	var text := ""
	var inside := false
	# The phonetic part (rPh) that Excel adds on its own for Japanese and Chinese is not cell content.
	var phonetic := false
	while xml.read() == OK:
		match xml.get_node_type():
			XMLParser.NODE_ELEMENT:
				match xml.get_node_name():
					"si":
						text = ""
						if xml.is_empty():
							result.append("")
					"rPh":
						phonetic = not xml.is_empty()
					"t":
						inside = not xml.is_empty() and not phonetic
			XMLParser.NODE_TEXT:
				if inside:
					text += xml.get_node_data()
			XMLParser.NODE_ELEMENT_END:
				match xml.get_node_name():
					"t":
						inside = false
					"rPh":
						phonetic = false
					"si":
						result.append(_clean(text))
	return result


## The rows of the first worksheet, each row being {column letter: content}.
static func _rows(zip: ZIPReader, shared: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var xml := XMLParser.new()
	xml.open_buffer(zip.read_file("xl/worksheets/sheet1.xml"))
	var column := ""
	var kind := ""
	var text := ""
	var inside := false
	while xml.read() == OK:
		match xml.get_node_type():
			XMLParser.NODE_ELEMENT:
				match xml.get_node_name():
					"row":
						if not xml.is_empty():
							result.append({})
					"c":
						column = xml.get_named_attribute_value_safe("r").rstrip("0123456789")
						kind = xml.get_named_attribute_value_safe("t")
						text = ""
					"v", "t":
						inside = not xml.is_empty()
			XMLParser.NODE_TEXT:
				if inside:
					text += xml.get_node_data()
			XMLParser.NODE_ELEMENT_END:
				match xml.get_node_name():
					"v", "t":
						inside = false
					"c":
						if text != "" and not result.is_empty():
							var index := int(text)
							result[-1][column] = (shared[index] if index < shared.size() else "") if kind == "s" else _clean(text)
	return result


## Excel writes line breaks in a few different ways; normalize them all to "\n".
static func _clean(text: String) -> String:
	return text.replace("_x000D_", "").replace("&#10;", "\n").replace("\r", "")
