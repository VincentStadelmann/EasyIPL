$ @ez:init
$
$ say "******************************************************************************"            
$ say " EZV6_UTKA_ALIGN_AND_XRAY.COM
$ say " 
$ say " COPYRIGHTS:
$ say "  Written by: Vincent Stadelmann 2018.10.20
$ say "  Copyright (c) 2021 Vincent Stadelmann
$ say "  Do not duplicate or distribute without written permission by author.
$ say " 
$ say " VERSION HISTORY:
$ say "   2018.02.23 Created       "
$ say "   2018.03.02 Added XRAY       "
$ say "   2021.03.07 EZ version      "
$ say "   2026.12.01 Updated syntax      "
$ say "   2026.12.08 Added filename of source ISQ in ALIGNED_ISQ_INFO      "
$ say " 
$ say " DESCRIPTION:
$ say "   Align image around Z. 
$ say "   Segment image and create 3D tif to visualize condyle. 
$ say "   Then create pseudo x-ray view used at next step to draw ROI
$ say "
$ say " PARAMETERS:
$ say "  ipl_misc1_0 : rotation angle
$ say "
$ say "******************************************************************************"            
$
$! Parse inputs
$   filename 		   ==  f$parse(ipl_isq,,,"name")
$   location 		   ==  f$parse(ipl_isq,,,"device") + f$parse(ipl_isq,,,"directory")
$
$! Parse parameters
$   sh sym ipl_misc1_*
$	rotation_angle = f$edit(ipl_misc1_0,"trim")
$
$! Directories & filenames
$   @ue:ezv6_utka_directories T
$   @ue:ezv6_utka_filenames T
$
$! Log process
$   @ez:data_logger 'PROCESSING_LOG' 'EZV6_UTKA_ALIGN_AND_XRAY' 'ipl_isq' "rotation_angle"
$
$ goto next
$ next:
$
$!-------------------------------------------------------------
$! STEP 1:  Cut AIM
$!-------------------------------------------------------------
$   @ez:isq_to_aim_gobjfit      'ipl_isq' 'ipl_gobj0' 'aim_filename' 0 true
$
$!-------------------------------------------------------------
$! STEP 2:  Align
$!-------------------------------------------------------------
$!  Make rotation matrix and apply to AIM and GOBJ
$    @ez:make_tmat			    'align_tmat' ROT_Z:'rotation_angle'            
$    @ez:transform			    'aim_filename'  'align_tmat' 'tmp_filename'  
$    @ez:boundbox	    		'tmp_filename' 'tmp_filename' 
$    @ez:set_header	       		'tmp_filename' 'aligned_aim_filename' 'vec_0' 'vec_0' 
$    @ez:aim_to_isq				'aligned_aim_filename' 'aligned_isq_filename' true false
$
$!-------------------------------------------------------------
$! STEP 3:  "Xray" Projection
$!-------------------------------------------------------------
$! Make pseudo-xray over full specimen thickness
$   @ez:get_geometry			'aligned_aim_filename' aln   
$   @ez:make_xray				'aligned_aim_filename' 'xray_aim_filename' 0 'aln__dim_z'
$   @ez:aim_to_isq				'xray_aim_filename' 'xray_isq_filename' true false
$
$!-------------------------------------------------------------
$! STEP 4:  Segment and 3D rendering
$!-------------------------------------------------------------
$! Segment and keep largest object
$   @ez:seg_gauss	     		'aligned_aim_filename' 'tmp_filename' 'ipl_lower0' 'ipl_upper0' 'ipl_sigma0' 'ipl_support0' 127
$   @ez:complab	         		'tmp_filename' 'aligned_seg_filename' 1 1 127
$
$! 3D rendering and TIF
$   @ez:get_aim_info            'aligned_seg_filename' scan
$   uct_3d_batch 				'aligned_preset_filename' 'aligned_seg_filename' 'aligned_tif_filename'
$   copy/log 					'aligned_tif_filename' 'tif_dir''scan__samp_namet'_aln.TIF 
$
$!-------------------------------------------------------------
$! STEP 5:  Cleanup
$!-------------------------------------------------------------
$   del 'tmp_filename';*
$   purge/log 'location'
$!
$ say "  "
$ say "!! EZV6_UTKA_ALIGN_AND_XRAY.COM: completed"
$ say "=========================================================="
$ exit
