$ say "=========================================================="
$ say "!!   EZV6_UTKA_DIRECTORIES.COM   "
$ say "!!   2026.12.03 V. Stadelmann      "
$ say "=========================================================="
$
$!-------------------------------------------------------------
$! Define Directories
$!-------------------------------------------------------------
$
$   PROJ_DIR           :== DK0:[MICROCT.DATA.PROJECTS.UTKA]
$   TIF_DIR            :== DK0:[MICROCT.DATA.PROJECTS.UTKA.TIF]
$   HISTO_DIR          :== DK0:[MICROCT.DATA.PROJECTS.UTKA.HISTO]
$   GOBJ_DIR           :== DK0:[MICROCT.DATA.PROJECTS.UTKA.GOBJ]
$
$ if (P1 .eqs. "T")
$   then 
$     sh sym *_dir
$ endif
$
$ say "!! EZV6_UTKA_DIRECTORIES.COM: completed"
$ say "=========================================================="
$ exit