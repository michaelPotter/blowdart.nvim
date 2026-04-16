
test:
	eval $(luarocks path --lua-version 5.1)
	luarocks test --local


.ONESHELL:
