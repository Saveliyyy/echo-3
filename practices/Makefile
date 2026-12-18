.PHONY: check python clean
check:
	$(MAKE) -C 01-portability check analyze memcheck
	$(MAKE) -C 02-lua check
	cd 03-languages && python3 check.py
	$(MAKE) -C 04-machines check
	cd 05-uvm && python3 -m unittest discover -v
python:
	python3 check.py
clean:
	$(MAKE) -C 01-portability clean
	$(MAKE) -C 02-lua clean
	$(MAKE) -C 04-machines clean
