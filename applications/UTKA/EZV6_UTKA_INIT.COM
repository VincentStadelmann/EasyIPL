$ @ez:init
$
$ say "******************************************************************************"            
$ say " EZV6_UTKA_INIT.COM ""
$ say " "
$ say " COPYRIGHTS:"
$ say "  Written by: Vincent Stadelmann 2018.10.20"
$ say "  Copyright (c) 2021 Vincent Stadelmann"
$ say "  Do not duplicate or distribute without written permission by author."
$ say " "
$ say " VERSION HISTORY:"
$ say "   2018.05.28 Created       "
$ say "   2021.03.07 EZ version      "
$ say "   2021.08.08 New ipl_misc use      "
$ say "   2026.12.01 Final version      "
$ say " "
$ say " DESCRIPTION:"
$ say "   Cut out holder biggest object, make gobj and make 3d view "
$ say ""
$ say " PARAMETERS:"
$ say "  ipl_misc1_0 : open/close"
$ say "  ipl_misc1_1 : peel gobj"
$ say "  ipl_misc1_2 : use cylinder gobj"
$ say "  ipl_misc1_3 : scale "
$ say ""
$ say "******************************************************************************"            
$
$! Parse inputs
$   filename 		   ==  f$parse(ipl_isq,,,"name")
$   location 		   ==  f$parse(ipl_isq,,,"device") + f$parse(ipl_isq,,,"directory")
$
$! Directories
$   @UE:EZV6_UTKA_DIRECTORIES T
$   @UE:EZV6_UTKA_FILENAMES F
$
$! Compute numerical parameters for open/close operations
$   open_dist   = f$element(0,",",ipl_misc1_0) ! open distance
$   close_dist  = f$element(1,",",ipl_misc1_0) ! close distance
$   close_delta = f$element(2,",",ipl_misc1_0) ! close delta
$
$! Peel distance
$   peel_dist   = ipl_misc1_1 
$
$! Fill offset
$   icalc 'peel_dist' + 'ipl_support1'
$   fill_offset = icalc_out
$
$! Apply GOBJ ?
$   apply_gobj_tf = ipl_misc1_2
$
$! Scale factor
$   scale_factor= ipl_misc1_3 
$
$! Z margin
$   z_margin = close_delta / scale_factor
$
$   sh sym close_*
$   sh sym peel_dist
$   sh sym open_dist
$   sh sym fill_offset
$   sh sym apply_gobj_tf
$   sh sym scale_factor
$   sh sym z_margin
$
$! Log process
$   @ez:data_logger 'processing_log' "EZV6_UTKA_INIT" 'ipl_isq' "ipl_misc1_0,ipl_misc1_1,ipl_misc1_2,ipl_misc1_3"
$
$ goto next
$ next:
$
$!-------------------------------------------------------------
$! STEP 1:  Cut AIM
$!-------------------------------------------------------------
$
$! If user draws a GOBJ save a copy and apply it. 
$! Otherwise use the generic cylinder GOBJ
$
$  if (apply_gobj_tf .eqs. "T") 
$    then 
$      copy/log 'ipl_gobj0' 'draft_gobj'
$  else
$    @ez:get_isq_header         'ipl_isq' isq
$    call is_in_list 'ISQ__VX_SIZE' "36.8,51.4" resolution_check
$    sh sym resolution_check
$ 
$    if (resolution_check .eqs. "TRUE")
$      then 
$         if (ISQ__VX_SIZE .eqs. "51.4") then ref_gobj = "CYLINDER_2044X2044_51UM.GOBJ"
$         if (ISQ__VX_SIZE .eqs. "36.8") then ref_gobj = "CYLINDER_2048X2048_36UM.GOBJ"
$         copy/log 'gobj_dir''ref_gobj' 'ipl_gobj0'
$      else 
$         ! no matching GOBJ
$         @ez:isq_to_aim 'ipl_isq' 'aim_filename'
$         goto skip_gobjfit	
$      endif
$  endif
$  ! Cut out AIM 
$   @ez:isq_to_aim_gobjfit		'ipl_isq' 'ipl_gobj0' 'tmp_filename' 
$   @ez:apply_gobj				'tmp_filename' 'ipl_gobj0' 'aim_filename'  'peel_dist'
$
$  skip_gobjfit:
$!-------------------------------------------------------------
$! STEP 2:  Scale down
$!-------------------------------------------------------------
$   @ez:scale                   'aim_filename' 'scale_filename'  'scale_factor' 
$
$!-------------------------------------------------------------
$! STEP 3:  Segment the largest object
$!-------------------------------------------------------------
$! Seg bone and soft tissues, create largest object GOBJ
$   @ez:seg_gauss	     		'scale_filename' 'tmp_filename' 'ipl_lower1' 'ipl_upper1' 'ipl_sigma1' 'ipl_support1' 127
$
$! Open/close to limit to largest object and smooth 
$   @ez:open					'tmp_filename' 'tmp_filename' 'open_dist' 1% 
$   @ez:close					'tmp_filename' 'tmp_filename' 'close_dist' 'close_delta'
$   @ez:boundbox                'tmp_filename' 'mask_filename'
$
$! Fill in the lost slices on the border and convert to gobj
$!   @ez:boundbox_z_fill_offset	'tmp_filename' 'mask_filename' 'fill_offset'
$
$!-------------------------------------------------------------
$! STEP 4:  Extrude the GOBJ vertically
$!-------------------------------------------------------------
$
$  @ez:get_geometry		         'mask_filename' mask
$
$! Calc min height = posz - margin 
$
$   icalc 'mask__pos_z' - 'z_margin'
$   gobj_pos_z = icalc_out
$   icalc 'mask__dim_z' + 'z_margin'
$   gobj_dim_z = icalc_out
$
$! Extrude the shape of the GOBJ
$   @ez:extrude_aim             'mask_filename' 'mask_filename'  Z 'gobj_pos_z','gobj_dim_z'
$   @ez:aim_to_gobj        		'mask_filename' 'mask_gobj'
$
$!-------------------------------------------------------------
$! STEP 5:  Segment and 3D rendering
$!-------------------------------------------------------------
$! Seg bone only for 3D rendering
$   @ez:apply_gobj				'scale_filename' 'mask_gobj' 'tmp_filename' 
$   @ez:seg_gauss	     		'tmp_filename' 'tmp_filename' 'ipl_lower0' 'ipl_upper0' 'ipl_sigma0' 'ipl_support0' 127
$   @ez:complab	         		'tmp_filename' 'seg_filename' 1 1 127
$
$! Print 3D to TIF
$   print3d:
$   say "!! 3D rendering "
$   uct_3d_batch                'preset_filename' 'seg_filename' 'tif_filename'
$   @ez:get_aim_info            'seg_filename' scan
$   copy/log 					'tif_filename' 'tif_dir''scan__samp_namet'.TIF 
$
$!-------------------------------------------------------------
$! STEP 6:  Scale up & convert
$!-------------------------------------------------------------
$   @ez:scale                   'mask_filename' 'mask_filename' 1 'scale_factor' false
$   @ez:aim_to_gobj        		'mask_filename' 'org_gobj'
$
$!-------------------------------------------------------------
$! STEP 4:  Cleanup
$!-------------------------------------------------------------
$!   purge/log 'location'
$!   delete/log 'tmp_filename';* 
$
$ sh sym tif_filename
$!
$ say "!! EZV6_UTKA_INIT.COM: completed"
$ say "=========================================================="
$ exit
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