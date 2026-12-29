# Graph colours

The JSON writer needs exactly nine bytes for a colour. Keep them on the stack until the writer consumes them.
Only a caller that needs the text after the call needs an allocation. Report an allocation failure with an empty
string, which cannot represent a valid colour.
