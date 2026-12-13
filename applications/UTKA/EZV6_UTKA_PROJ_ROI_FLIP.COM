$ @ez:init
$
$ say "******************************************************************************"            
$ say " EZV6_UTKA_PROJ_ROI_FLIP.COM"
$ say " "
$ say " COPYRIGHTS:"
$ say "  Written by: Vincent Stadelmann 2018.10.20"
$ say "  Copyright (c) 2021 Vincent Stadelmann"
$ say "  Do not duplicate or distribute without written permission by author."
$ say " 
$ say " VERSION HISTORY:"
$ say "   2018.02.27 V. Stadelmann       "
$ say "   2018.03.02 switch from cyl to x-ray ROI       "
$ say "   2018.03.21 seg bone, tb, ct masks and projs       "
$ say "   2018.04.09 stop after bone mask. Other masks in ALL_ROIS.COM" 
$ say "   2018.06.07 option to only run proj roi" 
$ say "   2021.03.07 EZ version      "
$ say "   2021.07.05 Suffix GOBJs names for LAT/MED      "
$ say "   2021.07.05 Adjusted yroi filenames      "
$ say "   2026.12.08 Files defined externally, Aligned ISQ defined in ALIGNED_ISQ_INFO "
$ say " 
$ say " DESCRIPTION:"
$ say "   Project the ROI drawn on the x-ray ISQ into the aligned 3D image. "
$ say "   Then flip image and ROIs in Y for side view. "
$ say "   Then rename Y gobjs with suffix. "
$ say ""
$ say " PARAMETERS: "
$ say "  ipl_misc1_0 : if true, ROI only "
$ say "  ipl_misc1_1 : M/L suffix "
$ say ""
$ say "******************************************************************************"            
$
$! Parse inputs 
$   filename 		   ==  f$parse(ipl_isq,,,"name")
$   location 		   ==  f$parse(ipl_isq,,,"device") + f$parse(ipl_isq,,,"directory")
$
$! Directories & filenames
$   @ue:ezv6_utka_directories T
$   @ue:ezv6_utka_filenames T
$   @ue:ezv6_utka_rois_filenames F
$ 
$!-------------------------------------------------------------
$! Adjust names based on M/L sides
$!-------------------------------------------------------------
$
$! Check that suffix is either M or L 
$  	call is_in_list 'ipl_misc1_1' "M","L" suffix_check 
$   if (suffix_check .eqs. "FALSE") then goto suffix_invalid
$   side == ipl_misc1_1
$
$! Log process
$   @ez:data_logger 'PROCESSING_LOG' "EZV6_UTKA_PROJ_ROI_FLIP" 'ipl_isq' "ipl_misc1_0,ipl_misc1_1"
$
$! Make a copy of ipl_gobj0 with side as suffix
$   xray_gobj  == ipl_gobj0 - ".GOBJ" + "_''side'.GOBJ"
$   copy/log 'ipl_gobj0' 'xray_gobj'
$
$! Replace SIDE in filenames:
$   y_roi_filename      == y_roi_filename - "_SIDE.AIM"  + "_''side'.AIM"
$   y_roi_gobj          == y_roi_gobj - "_SIDE.GOBJ" + "_''side'.GOBJ"
$   y_roi_vis_filename  == y_roi_vis_filename - "_SIDE.AIM" + "_''side'.AIM"
$   y_roi_tif_filename  == y_roi_tif_filename - "_SIDE.TIF" + "_''side'.TIF"
$   sh sym y_roi*
$
$ goto next
$ next:
$
$!-------------------------------------------------------------
$! STEP 1:  Project X-ray ROI into Z to create VOI 
$!-------------------------------------------------------------
$
$! Get AIM geometry
$   @ez:get_geometry		'aligned_aim_filename' aln
$
$! Calc max height = posz + dimz for projection of x_gobj
$   icalc 'aln__dim_z'+'aln__pos_z'
$   max_height = icalc_out
$
$! scale xray gobj in z -> column that contains repeat roi until max height
$   @ez:create_aim			'tmp_filename' 'aln__pos' 'aln__dim' 'aln__off' 'aln__els' char 127
$   @ez:scale	        	'xray_gobj' 'xproj_roi_gobj' 1 1,1,'max_height' true
$   @ez:apply_gobj	    	'tmp_filename' 'xproj_roi_gobj' 'xproj_roi_filename' 0 0
$   @ez:aim_to_gobj        	'xproj_roi_filename' 'xproj_roi_gobj'
$
$! Check if ROI only
$   if (ipl_misc1_0 .eqs "T") then goto roi_only
$
$!-------------------------------------------------------------
$! STEP 2:  Flip aligned AIM and create Y ISQ
$!-------------------------------------------------------------
$   @ez:make_tmat			'flip_xy_tmat' rot_x:-90
$   @ez:transform			'aligned_aim_filename'  'flip_xy_tmat' 'tmp_filename'
$   @ez:set_header	       	'tmp_filename' 'y_aim_filename' 
$   @ez:aim_to_isq			'y_aim_filename' 'y_isq_filename' true false
$
$!-------------------------------------------------------------
$! STEP 3:  Make overall GOBJ  in Y orientation
$!-------------------------------------------------------------
$   @ez:get_geometry        'y_aim_filename' yaim 
$   @ez:create_aim          'tmp_filename' 'yaim__pos' 'yaim__dim' 'yaim__offset' 'yaim__elsize'
$   @ez:aim_to_gobj         'tmp_filename' 'y_org_gobj'
$
$!-------------------------------------------------------------
$! STEP 4:  Segment bone for visualizations
$!-------------------------------------------------------------
$   @ez:seg_gauss	     	'y_aim_filename' 'tmp_filename' 'ipl_lower0' 'ipl_upper0' 'ipl_sigma0' 'ipl_support0' 127
$   @ez:complab_vol			'tmp_filename' 'tmp_filename' 2% 100%
$   @ez:boundbox	  		'tmp_filename' 'y_seg_filename' 0
$
$!-------------------------------------------------------------
$! STEP 5:  Flip GOBJs 
$!-------------------------------------------------------------
$
$! Jump here if rotated image already made
$  roi_only:
$
$! Flip ROI in Y :
$   @ez:transform			'xproj_roi_filename'  'flip_xy_tmat' 'tmp_filename' 1 0
$   @ez:set_header	       	'tmp_filename' 'y_roi_filename' 'vec_0' 'vec_0'
$   @ez:aim_to_gobj        	'y_roi_filename' 'y_roi_gobj'
$
$!-------------------------------------------------------------
$! STEP 6:  Visualisation in 3D
$!-------------------------------------------------------------
$
$! Visualize condyles ROIs
$   @ez:set_value_gobj		'y_seg_filename' 'y_roi_vis_filename' 'y_roi_gobj' 100,127,0
$
$   uct_3d_batch            'preset_roi1_filename' 'y_roi_vis_filename' 'y_roi_tif_filename'
$
$   @ez:get_aim_header		'y_aim_filename' scan
$   copy/log                'y_roi_tif_filename' 'tif_dir''scan__samp_namet'_yroi_'side'.tif
$
$!-------------------------------------------------------------
$! STEP 7:  Cleanup
$!-------------------------------------------------------------
$   del 'tmp_filename';*
$   purge 'location'
$!
$ say "  "
$ say "!! EZV6_UTKA_PROJ_ROI_FLIP.COM: completed"
$ say "=========================================================="
$ exit
$
$!-------------------------------------------------------------
$! Errors handling
$!-------------------------------------------------------------
$  suffix_invalid:
$    say "!! ERROR: Suffix ''ipl_misc1_1' is not M or L"
$    exit
$       
$ file_not_found:
$   say "!! ERROR: file not found..."
$   exit
$
$ missing_aligned_aim_filename:
$   say "!! ERROR: aligned_aim_filename empty"
$   exit
$
$!-------------------------------------------------------------
$! SUBROUTINES
$!-------------------------------------------------------------
$
$!===========================
$ LIST_PRINTOUT: SUBROUTINE
$! usage:
$! 	call LIST_PRINTOUT 'list_symbol' 'print_file'
$!
$ if (p1 .eqs. "")  then exit
$ if (p2 .eqs. "")  then p2 := sys$scratch:list_printout_tmp.txt
$
$ call get_list_length __lp_length 'p1'
$ !sh sym __lp_length
$ if (__lp_length .gt. 0) 
$   then 
$     open/write lpoutfile 'p2'
$     __j = 0
$     lp_j_loop:
$       __el_j = f$element(__j,",",p1)
$       write/symbol lpoutfile __el_j
$       __j = __j + 1
$       if (__j .lt. __lp_length) then goto lp_j_loop
$     close lpoutfile
$     type 'p2'
$ endif
$ if (p2 .eqs. "")  then delete/log sys$scratch:list_printout_tmp.txt;*
$ endsubroutine
$!===========================
$ GET_LIST_LENGTH: SUBROUTINE
$! usage:
$! 	call get_list_length list_length_symbol "e1,e2,e3,..."
$! or
$! 	call get_list_length list_length_symbol 'list_symbol'
$!
$ if (p2 .eqs. "")  then len = 0
$ if (p2 .nes. "")  then len = f$length(p2)
$ if (p2 .eqs. ",") then len = 0
$
$ j = 0
$ if (len .gt. 0) 
$   then 
$     get_list_length_j_loop_start:
$       el_j = f$element(j,",","''p2'")
$       if ("''el_j'" .eqs. ",") then goto get_list_length_j_loop_exit 
$       j = j + 1
$       if (j .le. len) then goto get_list_length_j_loop_start
$ endif
$
$ get_list_length_j_loop_exit:
$  'p1' == j
$
$ endsubroutine
$!===========================
$ IS_IN_LIST: SUBROUTINE
$! usage:
$! 	call is_in_list 'item_symbol' 'list_symbol' 'boolean_out_symbol'
$!
$ if (p1 .eqs. "")  then __return = "FALSE"
$ if (p2 .eqs. "")  then __return = "FALSE"
$
$ __return = "FALSE"
$ call get_list_length __list_length 'p2'
$ if (__list_length .gt. 0) 
$   then 
$     __j = 0
$     is_in_list_j_loop_start:
$       __el_j = f$element(__j,",",p2)
$       if (p1 .eqs. __el_j) then __return = "TRUE" 
$       __j = __j + 1
$       if (__j .le. __list_length) then goto is_in_list_j_loop_start
$ endif
$
$ if (p3 .eqs. "") then write sys$output "''__return'"
$ if (p3 .nes. "") then 'p3' == __return
$
$ endsubroutine
$!===========================
$ LIST_REMOVE_DUPLICATE: SUBROUTINE
$! usage:
$! 	call list_remove_duplicate 'input_list_symbol' 'output_list_symbol'
$!
$ if (p1 .eqs. "") then exit
$ if (p2 .eqs. "") then p2 = p1
$
$ __return = ""
$ call get_list_length __l_length 'p1'
$ !sh sym __l_length
$ if (__l_length .gt. 0) 
$   then 
$     __el_0 = f$element(0,",",p1)
$     __return = __el_0
$     !sh sym __return
$     __j = 1
$     rmdupl_j_loop:
$       !sh sym __j
$       __el_j = f$element(__j,",",p1)
$       !sh sym __el_j
$  	    call is_in_list '__el_j' '__return' __test_j
$       !sh sym __test_j
$       if (__test_j .eqs. "FALSE") then __return = __return + ",''__el_j'"
$       !sh sym __return
$       __j = __j + 1
$       !sh sym __j
$       if (__j .lt. __l_length) then goto rmdupl_j_loop
$ endif
$
$ 'p2' == __return
$
$ endsubroutine
$!===========================
$ LIST_APPEND: SUBROUTINE
$! usage:
$! 	call list_append output_list_symbol 'item' 'input_list'
$ if (p1 .eqs. "") then exit
$ if (p2 .eqs. "") 
$   then 
$     __lap_return = ""
$     goto lap_end
$ endif
$
$ call get_list_length __lap_length 'p3'
$ !sh sym __lap_length
$ if (__lap_length .gt. 0) 
$   then 
$     __lap_return = p3 + ",''p2'"
$   else
$    __lap_return = p2
$ endif
$ !sh sym __lap_return
$
$ lap_end:
$ 'p1' == __lap_return
$ endsubroutine
$
$!===========================