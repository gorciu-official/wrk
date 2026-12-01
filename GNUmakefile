help:
	@echo This is a GNUmakefile that uses Wine to build the WRK. On Windows, using native Makefiles using nmake
	@echo make implementation and native Windows tools is preferred. If you are on an Unix-like OS, you may 
	@echo continue by running the \"make kernel\" command.

kernel:
	@chmod +x ./WRK-v1.2/*.sh
	@./WRK-v1.2/build.sh

clean:
	@rm -f base/ntos/ke/BUILD/objamd64/*.obj base/ntos/ke/BUILD/objamd64/*.lib

afterclean: 
	@git restore WRK-v1.2/base/ntos/BUILD/
