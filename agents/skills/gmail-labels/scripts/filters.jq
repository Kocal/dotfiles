# Turns a JSON array of rules into a Gmail filter file that only adds labels.
# Usage: jq -rf filters.jq rules.json > gmail-filters.xml

def criteria: ["from", "to", "subject", "hasTheWord"];

def check:
  . as $rule
  | if type != "object" then error("Not a rule: \($rule | tojson)") else . end
  | ((keys_unsorted - criteria - ["label"]) as $unknown
    | if $unknown != [] then error("Unknown key \($unknown | join(", ")) in \($rule | tojson)") else . end)
  | if any(.[]; type != "string" or test("^\\s*$")) then error("Empty or non-text value in \($rule | tojson)") else . end
  | if has("label") | not then error("No label in \($rule | tojson)") else . end
  | if (keys_unsorted - ["label"]) == [] then error("No criterion in \($rule | tojson)") else . end;

def property($name; $value): "    <apps:property name='\($name)' value='\($value | @html)'/>";

def entry:
  . as $rule
  | [
      "  <entry>",
      "    <category term='filter'></category>",
      "    <title>Mail Filter</title>",
      "    <content></content>",
      (criteria[] | select($rule[.] != null) | property(.; $rule[.])),
      property("label"; $rule.label),
      property("sizeOperator"; "s_sl"),
      property("sizeUnit"; "s_smb"),
      "  </entry>"
    ]
  | join("\n");

if type != "array" or length == 0 then error("Expected a non-empty array of rules") else . end
| map(check)
| [
    "<?xml version='1.0' encoding='UTF-8'?>",
    "<feed xmlns='http://www.w3.org/2005/Atom' xmlns:apps='http://schemas.google.com/apps/2006'>",
    "  <title>Mail Filters</title>",
    (.[] | entry),
    "</feed>"
  ]
| join("\n")
