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
$   num_fname          ==  f$string(f$extract(1,7,filename))
$
$! Directories
$   @UE:EZV6_UTKA_DIRECTORIES.COM
$
$! Filenames
$   aim_filename      :=  'location''filename'.AIM
$   tmp_filename      :=  'location''filename'_TMP.AIM
$   seg_filename      :=  'location''filename'_SEG.AIM
$   tif_filename      :=  'location''filename'_3D.TIF
$   cyl_gobj          :=  'location''filename'_CYL.GOBJ
$   specimen_gobj     :=  'location''filename'.GOBJ
$   specimen_mask     :=  'location''filename'_MASK.AIM
$
$! Presets
$   d3_preset_filename:=   UU:3D_PRESET_UTKA_INIT.DAT
$
$   sh sym *_filename
$   sh sym *_gobj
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
$
$ goto next
$ next:
$
$! ISQ to AIM, mask and crop
$  if (apply_gobj_tf .eqs. "T")
$   then
$    copy/log 'ipl_gobj0' 'cyl_gobj'
$    @ez:isq_to_aim_gobjfit.com		'ipl_isq' 'cyl_gobj' 'tmp_filename'
$    @ez:apply_gobj.com				'tmp_filename' 'cyl_gobj' 'aim_filename'  'peel_dist'
$  else
$    @ez:isq_to_aim.com		        'ipl_isq' 'aim_filename'
$  endif
$
$! Create a mask than contains the largest object (incl. soft tissues)
$! Seg bone and soft tissues, create largest object GOBJ
$   @ez:seg_gauss.com	     		'aim_filename' 'tmp_filename' 'ipl_lower1' 'ipl_upper1' 'ipl_sigma1' 'ipl_support1' 127
$
$! Open/close to limit to largest object 
$   @ez:open.com					'tmp_filename' 'tmp_filename' 'open_dist' 2% 
$   @ez:close.com					'tmp_filename' 'tmp_filename' 'close_dist' 'close_delta'
$
$! Fill in the lost slices on the border and convert to gobj
$   @ez:boundbox_z_fill_offset.com	'tmp_filename' 'specimen_mask' 'fill_offset'
$   @ez:aim_to_gobj.com        		'specimen_mask' 'specimen_gobj'
$
$! Seg bone only for 3D rendering
$   @ez:apply_gobj.com				'aim_filename' 'specimen_gobj' 'tmp_filename' 
$   @ez:seg_gauss.com	     		'tmp_filename' 'tmp_filename' 'ipl_lower0' 'ipl_upper0' 'ipl_sigma0' 'ipl_support0' 127
$   @ez:complab.com	         		'tmp_filename' 'seg_filename' 1 1 127
$
$! Print 3D to TIF
$   print3d:
$   say "uct_3d_batch ''d3_preset_filename' ''seg_filename' ''tif_filename'"
$   uct_3d_batch 'd3_preset_filename' 'seg_filename' 'tif_filename'
$   copy 'tif_filename' 'tif_dir'
$
$! Finish:
$   purge/log 'location'
$   delete/log 'tmp_filename';*
$   rename/log 'seg_filename' 'seg_filename'  
$   rename/log 'specimen_gobj' 'specimen_gobj'  
$!
$ say "!! EZV6_UTKA_INIT.COM: completed"
$ say "=========================================================="
$ exit
$
