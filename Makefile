# makefile for OpTool
#

# The compiler and linker
FC	  = gfortran
LINKER	  = gfortran
FLAG_COMP = -DUSE_GFORTRAN

ifeq ($(ifort),true)
  FC	  = ifort
  LINKER  = ifort
  FLAG_COMP = -DUSE_IFORT
endif

# Multicore support
ifeq ($(multi),true)
    ifeq ($(ifort),true)
	MULTICORE = -qopenmp -fp-model strict
    else
	MULTICORE = -fopenmp
    endif
    FLAG_MULTI = -DUSE_MULTI
endif

# Debugging flags, including array checks
ifeq ($(debug),true)
  ifeq ($(ifort),true)
    DEBUGGING = -check all -traceback -check bounds -O0 -g -check -fpe1
  else	
    DEBUGGING = -fbounds-check -fbacktrace -O0 -ffpe-trap=invalid,zero,overflow -fcheck=all
  endif
endif

# CFITSIO support
ifeq ($(fits),true)
  FLAG_FITS		= -DUSE_FITSIO
  LIBS_FITS		= -lcfitsio -L/opt/homebrew/lib/ -L.
endif
# backward compatibility, some people might use fitsio instead of fits
ifeq ($(fitsio),true)
  FLAG_FITS		= -DUSE_FITSIO
  LIBS_FITS		= -lcfitsio -L/opt/homebrew/lib/ -L.
endif

ifeq ($(oldio),true)
  FLAG_IO = -DNO_F2003
endif

# Platform specific compilation options
ifeq ($(ifort),true)
  FLAG_ALL      = -O3 -g -extend-source -zero -prec-div $(DEBUGGING) $(MULTICORE)
  FLAG_LINUX    = -xHOST -fpp
  FLAG_OTHER    = -xHOST -fpp
  FLAG_MAC      = -xHOST -opt-prefetch -static-intel -fpp
else
  FLAG_ALL      = -O3 -g -fdefault-double-8 -fdefault-real-8 $(DEBUGGING) $(MULTICORE)
  FLAG_LINUX    = -cpp
  FLAG_OTHER    = -cpp
  FLAG_MAC      = -m64 -cpp
endif

# Combine the flags
# First some defaults for operating systems I know little about
# including WINDOWS.
FFLAGS  = $(FLAG_ALL) $(FLAG_OTHER) $(FLAG_FITS) $(FLAG_IO) $(FLAG_MULTI) $(FLAG_COMP)
LDFLAGS = $(FLAG_ALL) $(FLAG_OTHER) $(FLAG_FITS) $(FLAG_IO) $(FLAG_MULTI) $(FLAG_COMP)
LIBS    = $(LIBS_FITS)
# Now the well-tested settings for Linux and Mac
ifeq ($(shell uname),Linux)
  FFLAGS  = $(FLAG_ALL) $(FLAG_LINUX) $(FLAG_FITS) $(FLAG_IO) $(FLAG_MULTI) $(FLAG_COMP)
  LDFLAGS = $(FLAG_ALL) $(FLAG_LINUX) $(FLAG_FITS) $(FLAG_IO) $(FLAG_MULTI) $(FLAG_COMP)
  LIBS    = $(LIBS_FITS)
endif
ifeq ($(shell uname),Darwin)
  FFLAGS  = $(FLAG_ALL) $(FLAG_MAC) $(FLAG_FITS) $(FLAG_IO) $(FLAG_MULTI) $(FLAG_COMP)
  LDFLAGS = $(FLAG_ALL) $(FLAG_MAC) $(FLAG_FITS) $(FLAG_IO) $(FLAG_MULTI) $(FLAG_COMP)
  LIBS    = $(LIBS_FITS)
endif

# Object files to link
OBJS	= optool.o optool_guts.o optool_manual.o optool_refind.o optool_fractal.o optool_geofractal.o

# Program name and install location

# Operating system judgment
ifeq ($(OS),Windows_NT)
  EXE_EXT = .exe
else
  EXE_EXT =
endif

PROGRAM       = optool$(EXE_EXT)
bindir	      = ${HOME}/bin

# make actions 
all:		$(PROGRAM)


amin  ?= 0.005
amax  ?= 5.0
power ?= 3.5
abins  ?= 55

tmin  ?= 10
tmax  ?= 1500
tbins  ?= 15

lmin  ?= 0.001
lmax  ?= 5000
lnum  ?= 100

inputs:
		@echo amin amax power bins lmin lmax lnum tmin tmax tbins

std_dusts: 
		@echo Running standard dust model.....
		@echo Generating Olivine Tables
		@./optool -c ol-c-mg95 1 -a $(amin) $(amax) $(power) $(bins) -l optool_lam.dat -temp $(tmin) $(tmax) $(tbins) -dhs 
		@echo Generating Iron Tables
		@./optool -c iron 1 -a $(amin) $(amax) $(power) $(bins) -l optool_lam.dat -temp $(tmin) $(tmax) $(tbins) -dhs 
		@echo Generating Trovite Tables
		@./optool -c tro 1 -a $(amin) $(amax) $(power) $(bins) -l optool_lam.dat -temp $(tmin) $(tmax) $(tbins) -dhs 
		@echo Generating Refractory Organics Tables
		@./optool -c c-org 1 -a $(amin) $(amax) $(power) $(bins) -l optool_lam.dat -temp $(tmin) $(tmax) $(tbins) -dhs 
		@echo Generating Water Ice Tables
		@./optool -c h2o 1 -a $(amin) $(amax) $(power) $(bins) -l optool_lam.dat -temp $(tmin) $(tmax) $(tbins) -dhs 
		@echo Generating Volatiles Tables
		@./optool -c ch3oh-a 1 -a $(amin) $(amax) $(power) $(bins) -l optool_lam.dat -temp $(tmin) $(tmax) $(tbins) -dhs 
		@echo Generating Pyroxine Tables
		@./optool -c pyr-mg70 1 -a $(amin) $(amax) $(power) $(bins) -l optool_lam.dat -temp $(tmin) $(tmax) $(tbins) -dhs  
		@echo Tables generated, moving files into "Outputs folder"...
		@python3 shift_outputs.py


f_ol       ?= 0.26739107
f_iron     ?= 0.02695217
f_tro      ?= 0.06061575
f_c-org    ?= 0.37605199
f_h2o      ?= 0.12677107
f_vol      ?= 0.06413125
f_pyr      ?= 0.07808672
f_iron_new ?= 0.06546063435071953 #this is for at high temperatures where troilite has split into gas and metallic iron
dhs_fact   ?= 0


test:
		@echo Running standard dusts in one go: MRN dist
		./optool -c ol-c-mg95 $(f_ol)  -c iron $(f_iron) -c tro $(f_tro) -c c-org $(f_c-org) -c h2o $(f_h2o) -c ch3oh-a $(f_vol) -c pyr-mg70 $(f_pyr)\
		-a 0.005 2.5 3.5 50 -l optool_lam.dat -temp $(tmin) $(tmax) $(tbins) -dhs $(dhs_fact)
		@mv general_cross_sections_ol-c-mg95.dat general_cross_sections_0.dat
		@mv planck_cross_sections_ol-c-mg95.dat planck_cross_sections_0.dat

		./optool -c ol-c-mg95 $(f_ol)  -c iron $(f_iron) -c tro $(f_tro) -c c-org $(f_c-org) -c ch3oh-a $(f_vol) -c pyr-mg70 $(f_pyr)\
		-p 0.11919618 -a 0.005 2.5 3.5 50 -l optool_lam.dat -temp $(tmin) $(tmax) $(tbins) -dhs $(dhs_fact)
		@mv general_cross_sections_ol-c-mg95.dat general_cross_sections_1.dat
		@mv planck_cross_sections_ol-c-mg95.dat planck_cross_sections_1.dat

		./optool -c ol-c-mg95 $(f_ol)  -c iron $(f_iron) -c tro $(f_tro) -c c-org $(f_c-org) -c pyr-mg70 $(f_pyr)\
		-p 0.3317165 -a 0.005 2.5 3.5 50 -l optool_lam.dat -temp $(tmin) $(tmax) $(tbins) -dhs $(dhs_fact)
		@mv general_cross_sections_ol-c-mg95.dat general_cross_sections_2.dat
		@mv planck_cross_sections_ol-c-mg95.dat planck_cross_sections_2.dat

		./optool -c ol-c-mg95 $(f_ol)  -c iron $(f_iron) -c tro $(f_tro) -c pyr-mg70 $(f_pyr)\
		-p 0.79102061 -a 0.005 2.5 3.5 50 -l optool_lam.dat -temp $(tmin) $(tmax) $(tbins) -dhs $(dhs_fact)
		@mv general_cross_sections_ol-c-mg95.dat general_cross_sections_3.dat
		@mv planck_cross_sections_ol-c-mg95.dat planck_cross_sections_3.dat

		./optool -c ol-c-mg95 $(f_ol)  -c iron $(f_iron_new) -c pyr-mg70 $(f_pyr)\
		-p 0.80792168 -a 0.005 2.5 3.5 50 -l optool_lam.dat -temp $(tmin) $(tmax) $(tbins) -dhs $(dhs_fact)
		@mv general_cross_sections_ol-c-mg95.dat general_cross_sections_4.dat
		@mv planck_cross_sections_ol-c-mg95.dat planck_cross_sections_4.dat

		./optool -c ol-c-mg95 $(f_ol) -c pyr-mg70 $(f_pyr)\
		-p 0.8218579 -a 0.005 2.5 3.5 50 -l optool_lam.dat -temp $(tmin) $(tmax) $(tbins) -dhs $(dhs_fact)
		@mv general_cross_sections_ol-c-mg95.dat general_cross_sections_5.dat
		@mv planck_cross_sections_ol-c-mg95.dat planck_cross_sections_5.dat

		./optool -c pyr-mg70 $(f_pyr)\
		-p 0.86535787 -a 0.005 2.5 3.5 50 -l optool_lam.dat -temp $(tmin) $(tmax) $(tbins) -dhs $(dhs_fact)
		@mv general_cross_sections_pyr-mg70.dat general_cross_sections_6.dat
		@mv planck_cross_sections_pyr-mg70.dat planck_cross_sections_6.dat

install:	$(PROGRAM)
		cp optool$(EXE_EXT) optool2tex optool-complete $(bindir)

full:;		make multi=true fits=true
multi:;		make multi=true
it:;		make clean
		make multi=true
		make clean1
it2:;		make clean
		make full
		*
		make clean1
cleanoutput:;   rm -rf dustkap*.dat dustkap*.fits dustkap*.inp optool_mix.lnk optool_sd.dat optool_lam.dat optool_tmp_output_dir_*
cleanlatex:;	rm -rf *.tex *.aux *.log *.dvi *.blg *.bbl auto optool.pdf
cleanpython:;	rm -rf optool.dSYM tmp.py __pycache__
cclean:;	rm -f $(OBJS) $(PROGRAM)
clean:;		make clean1
		rm -rf $(PROGRAM) optool.egg-info
clean1:;	rm -f $(OBJS) *.mod *.i *.html
		make cleanoutput cleanlatex cleanpython
		rm -rf *~ \#*  selftest_optool

manual:;        /Applications/Emacs.app/Contents/MacOS/Emacs UserGuide.org \
		     --batch -f org-ascii-export-to-ascii --kill
		maint/bake_manual.pl > optool_manual.f90
		rm UserGuide.txt
pdf:;		/Applications/Emacs.app/Contents/MacOS/Emacs -l maint/bake_manual.el \
		     UserGuide.org --batch -f org-latex-export-to-pdf --kill
ingest:;	echo Compiling in datasets in lnk_data...
		./maint/ingestlnk.pl lnk_data/*.lnk > optool_refind.f90

release:;	make clean
		make pdf
		make manual
		make ingest
		make clean
		git add *
		git commit -m "Release $(version)"
		git tag release_$(version)
		git push
		git push origin release_$(version)

.SUFFIXES : .o .f .f90

.f.o:
	$(FC) $(LDFLAGS) -c $<

.f90.o:
	$(FC) $(LDFLAGS) -c $<

$(PROGRAM):     $(OBJS)
		$(LINKER) $(LDFLAGS) $(OBJS) $(LIBS) -o $(PROGRAM)


