class_name NumericValidation
extends RefCounted
## Strict numeric guards for data decoded from JSON, where integer tokens may arrive as floats.

static func is_integer_value(value: Variant) -> bool:
	if not (value is int or value is float):
		return false
	var number := float(value)
	return not is_nan(number) and not is_inf(number) and floorf(number) == number
