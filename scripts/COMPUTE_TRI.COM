$!************************* EZ_IPL *****************************************
$!
$! COMPUTE_TRI.COM
$!
$! COPYRIGHTS:
$!  Written by: Vincent Stadelmann
$!  Copyright (c) 2018-2026 Vincent Stadelmann/EasyIPL
$!  Do not duplicate or distribute without written permission by author.
$!
$! DESCRIPTION:
$!  Computes triangulated surface, volume and plate thickness.
$!  Results are returned as symbols based on the output variable name.
$!
$! USAGE:
$!  @ez:compute_tri 'aim_file' 'variable_out' 'borders_vec' 'log_file'
$!
$! PARAMETERS:
$!  P1  : Input segmented AIM
$!  P2* : Output variable prefix (*aim)
$!  P3* : Border vector (*0,0,0)
$!  P4* : Log filename (*eval_logfile2)
$!
$! OUTPUTS:
$!  (P2)__surf : Triangulated surface
$!  (P2)__vol  : Volume
$!  (P2)__th   : Plate thickness
$!
$! NOTES:
$!  The XY border keeps the full surface; no Z border is added so that
$!  The scan cutting planes are removed from the triangulation.
$!
$! VERSION HISTORY:
$!  2026.12.03 Reconstructed from GET_TRI_SVTH / GET_TRI logic.
$!
$!***************************************************************************
$!
$ say = "write sys$output"
$ set output_rate=00:00:01
$ say " "
$ say "=========================================================="
$ say "!! COMPUTE_TRI.COM:"
$ say "=========================================================="
$!
$ if (p1 .eqs. "") then goto terminate
$ if (p2 .eqs. "") then p2 := aim
$ if (p3 .eqs. "") then p3 = "0,0,0"
$ if (p3 .eqs. "0") then p3 = "0,0,0"
$ if (p4 .eqs. "") then p4 = eval_logfile2
$
$ @ez:vector__parse 'p3' __ct_border
$ if (__ct_border__h .nes. "V") then goto terminate
$
$  show symbol p1
$  show symbol p2
$  show symbol p3
$  show symbol p4
$
$! Select this call's TRI results from the evaluation log.
$ if ("''get__tri_skip'" .eqs. "") then get__tri_skip == 0
$ if (get__tri_skip .nes. "") then skip := "/skip=''get__tri_skip'"
$ if (get__tri_skip .eq. 0) then skip := ""
$ get__tri_skip == get__tri_skip + 1
$ show symbol skip
$ show symbol get__tri_skip
$
$ IPL_BATCH

/db_scanco_activate
  -write                     false

/read
  -name                      seg
  -filename                  "p1

/bounding_box_cut
  -input                     seg
  -output                    obj
  -z_only                    false
  -border                    "__ct_border__1 "__ct_border__2 "__ct_border__3

/tri_da_metric_db
  -input                     obj
  -output                    tri
  -gobj_filename             none
  -peel_iter                 0
  -ip_sigma                  0.000000
  -ip_support                0
  -ip_threshold              50
  -nr_ave_iter               2
  -t_dir_radius              2
  -epsilon                   1.200000
  -size_image                512 512
  -scale_image               0.700000
  -edges                     false
  -nr_views                  0

..
$ wait 00:00:02
$
$! Read TRI metrics from the log and expose them as EasyIPL symbols.
$ pipe search 'p4' "!> S         =" 'skip' | (read sys$pipe line ; define/job/nolog line_log &line)
$ line_sym = f$trnlnm("line_log")
$ aimsurf = f$edit(line_sym - "!> S         =", "trim,compress")
$ aim_surf = f$element(0, " ", aimsurf)
$ 'p2'__surf == aim_surf
$
$ pipe search 'p4' "!> V         =" 'skip' | (read sys$pipe line ; define/job/nolog line_log &line)
$ line_sym = f$trnlnm("line_log")
$ aimvol = f$edit(line_sym - "!> V         =", "trim,compress")
$ aim_vol = f$element(0, " ", aimvol)
$ 'p2'__vol == aim_vol
$
$ pipe search 'p4' "!> Tb.Th(pl) =" 'skip' | (read sys$pipe line ; define/job/nolog line_log &line)
$ line_sym = f$trnlnm("line_log")
$ aimth = f$edit(line_sym - "!> Tb.Th(pl) =", "trim,compress")
$ aim_th = f$element(0, " ", aimth)
$ 'p2'__th == aim_th
$
$ show symbol 'p2'__*
$ say "!! COMPUTE_TRI.COM: completed"
$ say "=========================================================="
$ exit
$
$ terminate:
$  @ez:helper COMPUTE_TRI.COM
$ exit
