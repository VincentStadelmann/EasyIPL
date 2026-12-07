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
$ say " 
$ say " DESCRIPTION:"
$ say "   Project the ROI drawn on the x-ray ISQ into the 3D image. "
$ say "   Then flip image and ROIs in Y for side view. "
$ say "   Then rename Y gobjs with suffix. "
$ say ""
$ say " PARAMETERS: "
$ say "  ipl_misc1_0 : if true, ROI only "
$ say "  ipl_misc1_1 : M/L suffix "
$ say "  eval_fname0 : new first letter for files in Y space (normally "Y") "
$ say ""
$ say "******************************************************************************"            
$
$! Parse inputs 
$! (x-ray space)
$   filename 		   ==  f$parse(ipl_isq,,,"name")
$   location 		   ==  f$parse(ipl_isq,,,"device") + f$parse(ipl_isq,,,"directory")
$
$! Define filename in YZ space:
$   filename           ==   eval_fname0+f$string(f$extract(1,7,filename))
$
$! Directories & filenames
$   @ue:ezv6_utka_directories.com T
$   @ue:ezv6_utka_filenames.com F 
$
$! Get original filename
$! (get file info from MeasNo)
$   @ue:evalv6_start_get_file_sample_name.com 'ipl_measno'
$   if file .eqs. "" then goto file_not_found
$
$   filename 		   ==  f$parse(file,,,"name")
$   location 		   ==  f$parse(file,,,"device") + f$parse(file,,,"directory")
$
$! Fix name back to G*** In case G**.ISQ has been deleted to save space. 
$!   filename           ==   "G"+f$string(f$extract(1,7,filename))
$
$   rot_filename      :=  'location''filename'_rot.aim
$   xroi_filename     :=  'location''filename'_xroi.aim
$   xroi_gobj         :=  'location''filename'_xroi.gobj
$   flip_xy_tmat      :=  'location''filename'_flipxy.tmat
$
$!-------------------------------------------------------------
$! STEP 0:  Adjust names based on M/L sides
$!          Get AIM Geometry
$!          (DO NOT SKIP)
$!-------------------------------------------------------------
$
$! Check that suffix is either M or L 
$  	call is_in_list 'ipl_misc1_1' "M","L" suffix_check 
$   if (suffix_check .eqs "FALSE") 
$     then 
$       say "Suffix ''ipl_misc1_1' is not M or L"
$       goto finish
$   endif 
$
$!  Make a copy of ipl_gobj0 with side as suffix
$   ipl_gobj0_new  = ipl_gobj0 - ".GOBJ" + "_''ipl_misc1_1'.GOBJ"
$   copy/log 'ipl_gobj0' 'ipl_gobj0_new'
$
$! Adjust output names:
$   yroi_filename  == yroi_filename - "_YROI.AIM"  + "_''ipl_misc1_1'.AIM"
$   yroi_gobj      == yroi_gobj - "_YROI.GOBJ" + "_''ipl_misc1_1'.GOBJ"
$   sh sym yroi*
$
$! Get AIM geometry
$   @ez:get_geometry.com		'rot_filename' rot 
$
$! Check if ROI only
$   if (ipl_misc1_0 .eqs "T") then goto roi_only
$
$ goto next
$ next:
$
$!-------------------------------------------------------------
$! STEP 1:  Flip rot AIM and create Y ISQ and segment
$!-------------------------------------------------------------
$   @ez:make_tmat.com			'flip_xy_tmat' ROT_X:-90
$   @ez:transform.com			'rot_filename'  'flip_xy_tmat' 'tmp_filename' 
$   @ez:set_header.com	       	'tmp_filename' 'aim_filename' 
$   @ez:aim_to_isq.com			'aim_filename' 'isq_filename' true false
$
$!-------------------------------------------------------------
$! STEP 2:  Make overall GOBJ  "Yxxxx.GOBJ" 
$!-------------------------------------------------------------
$    @ez:get_geometry.com     'aim_filename' aim 
$    @ez:create_aim           'tmp_filename' 'aim__pos' 'aim__dim' 'aim__offset' 'aim__elsize'
$    @ez:aim_to_gobj.com      'tmp_filename' 'org_gobj'
$
$!-------------------------------------------------------------
$! STEP 3:  Segment bone for visualizations
$!-------------------------------------------------------------
$   @ez:seg_gauss.com	     	'aim_filename' 'seg_filename' 'ipl_lower0' 'ipl_upper0' 'ipl_sigma0' 'ipl_support0' 127
$   @ez:complab_vol.com			'seg_filename' 'tmp_filename' 2% 100%
$   @ez:boundbox.com	  		'tmp_filename' 'bone_filename' 0
$
$!-------------------------------------------------------------
$! STEP 4:  Project X-ray ROI into Z to create VOI 
$!          and flip VOI in YZ space 
$!-------------------------------------------------------------
$
$! Jump here if rotated image already made
$  roi_only:
$
$! Calc max height = posz + dimz for projection of x_gobj
$!!!! IF G***_ROT.AIM HAS BEEN DELETED USE y**.AIM dimensions and switch y <-> z dims  
$   icalc 'rot__dim_z'+'rot__pos_z'
$   max_height = icalc_out
$
$! Scale xray gobj in Z -> column that contains repeat ROI until max height
$   @ez:create_aim.com			'tmp_filename' 'rot__pos' 'rot__dim' 'rot__off' 'rot__els' char 127
$   @ez:scale.com	        	'ipl_gobj0_new' 'xroi_gobj' 1 1,1,'max_height' true
$   @ez:apply_gobj.com	    	'tmp_filename' 'xroi_gobj' 'xroi_filename' 0 0
$   @ez:aim_to_gobj.com        	'xroi_filename' 'xroi_gobj'
$
$! Flip in Y :
$   @ez:transform.com			'xroi_filename'  'flip_xy_tmat' 'tmp_filename' 1 0
$   @ez:set_header.com	       	'tmp_filename' 'yroi_filename' 'vec_0' 'vec_0'
$   @ez:aim_to_gobj.com        	'yroi_filename' 'yroi_gobj'
$
$!-------------------------------------------------------------
$! STEP 5:  Visualisation in 3D
$!-------------------------------------------------------------
$
$! Visualize condyles ROIs
$    vis_filename  == vis1_filename - "_ROI.AIM" + "_''ipl_misc1_1'.AIM"
$    tif_filename  == tif1_filename - "_ROI.TIF" + "_''ipl_misc1_1'.TIF"
$    sh sym vis_filename
$    sh sym tif_filename
$
$    @ez:set_value_gobj.com		'bone_filename' 'vis_filename' 'yroi_gobj' 100,127,0
$
$    @ez:get_aim_header.com		'aim_filename' scan
$    uct_3d_batch 'preset1_filename' 'vis_filename' 'tif_filename'
$    copy/log 'tif_filename' 'tif_dir''scan__samp_namet'_vis1_'ipl_misc1_1'.TIF
$
$  goto finish
$  finish:
$   del 'tmp_filename';*
$   purge 'location'
$!
$ say "  "
$ say "!! EZV6_UTKA_PROJ_ROI_FLIP.COM: completed"
$ say "=========================================================="
$ exit
$
$ file_not_found:
$   say "!! ERROR: file not found..."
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