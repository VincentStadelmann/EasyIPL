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
$ say ""
$ say "******************************************************************************"            
$
$! Parse inputs
$   filename 		   ==  f$parse(ipl_isq,,,"name")
$   location 		   ==  f$parse(ipl_isq,,,"device") + f$parse(ipl_isq,,,"directory")
$ !  num_fname          ==  f$string(f$extract(1,7,filename))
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
$   sh sym close_*
$   sh sym peel_dist
$   sh sym open_dist
$   sh sym fill_offset
$   sh sym apply_gobj_tf
$   sh sym ipl_misc*
$
$! Log process
$   @ez:data_logger 'processing_log' "EZV6_UTKA_INIT" 'ipl_isq' "ipl_misc1_0,ipl_misc1_1,ipl_misc1_2"
$
$ goto next
$ next:
$
$!-------------------------------------------------------------
$! STEP 1:  Cut AIM
$!-------------------------------------------------------------
$  if (apply_gobj_tf .eqs. "T")
$   then
$    copy/log 'ipl_gobj0' 'init_gobj'
$    @ez:isq_to_aim_gobjfit		'ipl_isq' 'init_gobj' 'tmp_filename'
$    @ez:apply_gobj				'tmp_filename' 'init_gobj' 'aim_filename'  'peel_dist'
$  else
$    @ez:isq_to_aim		        'ipl_isq' 'aim_filename'
$  endif
$
$!-------------------------------------------------------------
$! STEP 2:  Segment the largest object
$!-------------------------------------------------------------
$! Seg bone and soft tissues, create largest object GOBJ
$   @ez:seg_gauss	     		'aim_filename' 'tmp_filename' 'ipl_lower1' 'ipl_upper1' 'ipl_sigma1' 'ipl_support1' 127
$
$! Open/close to limit to largest object and smooth 
$   @ez:open					'tmp_filename' 'tmp_filename' 'open_dist' 2% 
$   @ez:close					'tmp_filename' 'tmp_filename' 'close_dist' 'close_delta'
$
$! Fill in the lost slices on the border and convert to gobj
$   @ez:boundbox_z_fill_offset	'tmp_filename' 'tmp_filename' 'fill_offset'
$   @ez:aim_to_gobj        		'tmp_filename' 'specimen_gobj'
$
$!-------------------------------------------------------------
$! STEP 3:  Segment and 3D rendering
$!-------------------------------------------------------------
$! Seg bone only for 3D rendering
$   @ez:apply_gobj				'aim_filename' 'specimen_gobj' 'tmp_filename' 
$   @ez:seg_gauss	     		'tmp_filename' 'tmp_filename' 'ipl_lower0' 'ipl_upper0' 'ipl_sigma0' 'ipl_support0' 127
$   @ez:complab	         		'tmp_filename' 'seg_filename' 1 1 127
$
$! Print 3D to TIF
$   print3d:
$   say "!! 3D rendering with "
$   say "$ uct_3d_batch ''preset_filename' ''seg_filename' ''tif_filename'"
$   uct_3d_batch 'preset_filename' 'seg_filename' 'tif_filename'
$   copy 'tif_filename' 'tif_dir'
$
$!-------------------------------------------------------------
$! STEP 4:  Cleanup
$!-------------------------------------------------------------
$   purge/log 'location'
$   delete/log 'tmp_filename';* 
$!
$ say "!! EZV6_UTKA_INIT.COM: completed"
$ say "=========================================================="
$ exit
$