$ @ez:init
$
$ say "******************************************************************************"            
$ say " EZV6_UTKA_ROTATE.COM
$ say " 
$ say " COPYRIGHTS:
$ say " 
$ say " VERSION HISTORY:
$ say "!!   2022.09.02 
$ say "!!   2026.12.07 
$ say " 
$ say " DESCRIPTION:
$ say "  Cut and rotate images around one or two X or Y axes
$ say "
$ say " PARAMETERS:
$ say "  ipl_misc1_0 = Rotation axis (X or Y, one or two; comma-separated)
$ say "  ipl_misc1_1 = Rotation angle(s), one for each axis
$ say "	 eval_fname0 : new first letter of rotated and cropped images ("R")
$ say "******************************************************************************"            
$
$! Parse inputs
$   filename 	  ==  f$parse(ipl_isq,,,"name")
$   location      ==  f$parse(ipl_isq,,,"device") + f$parse(ipl_isq,,,"directory")
$
$! Filenames
$   show_filenames :== false   ! == "false"
$   @ue:ezv6_tka_filenames.com
$
$	frame_gobj 		  :== 'location''filename'_FRAME.gobj
$	f_aim_filename	  :== 'location''filename'_FRAME.AIM
$	rot_fname         =   eval_fname0+f$string(f$extract(1,7,filename)) ! replace first letter by "R"
$
$	f_rotisq_filename :== 'location''rot_fname'.ISQ
$	f_rot_filename    :== 'location''rot_fname'.AIM
$
$	rotation_axis = f$edit(ipl_misc1_0,"trim,upcase")
$	rotation_angle = f$edit(ipl_misc1_1,"trim")
$	
$   call get_list_length rotation_count 'rotation_axis'
$   call get_list_length angle_count 'rotation_angle'
$   sh sym rotation_axis
$   sh sym rotation_angle
$
$   if (rotation_count .gt. 2) then goto invalid_rotation
$   if (angle_count .gt. 2) then goto invalid_rotation
$   if (rotation_count .ne. angle_count) then goto invalid_rotation
$   if (rotation_count .eq. 0) then goto rotation_inputs_valid
$
$   rotation_index = 0
$   validate_rotation_loop:
$     rotate_axis = f$element(rotation_index,",",rotation_axis)
$     call is_in_list 'rotate_axis' "X,Y" axis_is_valid
$     if (axis_is_valid .eqs. "FALSE") then goto invalid_rotation
$     rotation_index = rotation_index + 1
$     if (rotation_index .lt. rotation_count) then goto validate_rotation_loop
$
$   rotation_inputs_valid:
$
$!-------------------------------------------------------------
$! STEP 1:  Rotate 
$!-------------------------------------------------------------
$! Get aim
$	 @ez:isq_to_aim_gobjfit.com 'ipl_isq' 'frame_gobj' 'f_aim_filename' 0 true
$
$! Rotate and Cut out 
$!  make a rotation matrix, apply it to the AIM, then cut out the image
$   if (rotation_count .eq. 0) then goto no_rotation
$
$   rotate_tmp_filename = location+filename+"_ROT_TMP.AIM"
$   rotate_input = f_aim_filename
$   rotation_index = 0
$
$   rotate_loop:
$     rotate_axis = f$element(rotation_index,",",rotation_axis)
$     rotate_angle = f$element(rotation_index,",",rotation_angle)
$
$     rotation_instruction = "ROT_"+rotate_axis+":"+rotate_angle
$     if (rotation_index .eq. 0)
$       then
$         rotate_output = tmp_filename
$       else
$         rotate_output = rotate_tmp_filename
$     endif
$
$     @ez:make_tmat.com         'rot_tmat' 'rotation_instruction'
$     @ez:transform.com         'rotate_input' 'rot_tmat' 'rotate_output'
$     @ez:boundbox.com          'rotate_output' 'tmp_filename'
$
$     rotate_input = tmp_filename
$     rotation_index = rotation_index + 1
$     if (rotation_index .lt. rotation_count) then goto rotate_loop
$     goto rotation_done
$
$   no_rotation:
$     @ez:boundbox.com          'f_aim_filename' 'tmp_filename'
$
$   rotation_done:
$
$	@ez:set_header.com	       		'tmp_filename' 'f_rot_filename' 'vec_0' 'vec_0'
$ 	@ez:aim_to_isq.com				'f_rot_filename' 'f_rotisq_filename' true false
$   if (rotation_count .eq. 2) then delete 'rotate_tmp_filename';*
$
$!-------------------------------------------------------------
$! STEP 7:  Cleanup
$!-------------------------------------------------------------
$ 
$   completed:
$   purge 'location' ! /log
$
$!
$ say "  "
$ say "!! EZV6_UTKA_ROTATE: completed"
$ say "=========================================================="
$ exit
$
$ invalid_rotation:
$   say "!! Invalid rotation input. Use one or two X/Y axes and one matching angle per axis."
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
$       if (__
j .lt. __lp_length) then goto lp_j_loop
$     close lpoutfile
$     type 'p2'
$ endif$ if (p2 .eqs. "")  then delete/log sys$scratch:list_printout_tmp.txt;*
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
$ endif$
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
$ endif$
$ if (p3 .eqs. "") then write sys$output "''__return'"
$ if (p3 .nes. "") then 'p3' == __return
$
$ endsubroutine
$!===========================
$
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
$ endif$
$ call get_list_length __lap_length 'p3'
$ !sh sym __lap_length
$ if (__lap_length .gt. 0) 
$   then 
$     __lap_return = p3 + ",''p2'"
$   else
$    __lap_return = p2
$ endif$ !sh sym __lap_return
$
$ lap_end:
$ 'p1' == __lap_return
$ endsubroutine
$
$!===========================
$ SUFFIX_IT: SUBROUTINE
$! Usage:
$! 	call suffix_it output_name 'input_name' 'suffix'
$   if (p1 .eqs. "") then exit
$   if (p2 .eqs. "") then exit
$   if (p3 .eqs. "") then exit
$
$! Parse inputs
$   __sf_name =  f$parse(p2,,,"name")
$   __sf_loc  =  f$parse(p2,,,"device") + f$parse(p2,,,"directory")
$   __sf_type =  f$parse(p2,,,"type") 
$
$! Build name
$   __sf_return :== '__sf_loc''__sf_name'_'p3''__sf_type'
$   !sh sym __sf_*
$  
$ 'p1' == __sf_return
$ endsubroutine
$
$!===========================
