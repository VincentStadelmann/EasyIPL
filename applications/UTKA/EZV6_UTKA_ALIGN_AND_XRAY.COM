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
$   sh sym ipl_misc*
$   sh sym filename
$   sh sym location
$
$! Directories & filenames
$   @ue:ezv6_utka_directories.com t 
$   @ue:ezv6_utka_filenames.com t
$
$ goto next
$! Write aligned image filename for later use. 
$    aligned_isq_info   :=  'location'aligned_file_info.txt ! Contains name of image used for analysis (rotated or original)
$
$    OPEN/WRITE OUTPUT_FILE 'aligned_isq_info'
$    WRITE OUTPUT_FILE "$! EZV6_UTKA_ALIGN_AND_XRAY Parameters:"
$    WRITE OUTPUT_FILE "$!  Angle : ''ipl_misc1_0'"
$    WRITE OUTPUT_FILE "$!  Original ISQ : ''ipl_isq'"
$
$    WRITE OUTPUT_FILE "$! Aligned image filename"
$    WRITE OUTPUT_FILE "$   ALIGNED_ISQ_FILENAME :== ''aligned_isq_filename'"
$    WRITE OUTPUT_FILE "$   ALIGNED_FILENAME     :== ''aligned_filename'"
$    CLOSE OUTPUT_FILE
$
$    type 'aligned_isq_info'
$
$ next:
$
$! ISQ to AIM, mask and bounding box
$   @ez:isq_to_aim_gobjfit.com      'ipl_isq' 'ipl_gobj0' 'aim_filename' 0 true
$
$! Align
$!  make rotation matrix and apply to AIM and GOBJ
$   @ez:make_tmat.com			    'aln_tmat' ROT_Z:'ipl_misc1_0'            
$   @ez:transform.com			    'aim_filename'  'aln_tmat' 'tmp_filename'  
$   @ez:boundbox.com	    		'tmp_filename' 'tmp_filename' 
$   @ez:set_header.com	       		'tmp_filename' 'aligned_filename' 'vec_0' 'vec_0' 
$   @ez:aim_to_isq.com				'aligned_filename' 'aligned_isq_filename' true false
$
$! Make pseudo-xray over full specimen thickness
$   @ez:get_geometry.com			'aligned_filename' aln   
$   @ez:make_xray.com				'aligned_filename' 'xray_filename' 0 'aln__dim_z'
$   @ez:aim_to_isq.com				'xray_filename' 'xray_isq_filename' true false
$
$! Segment and keep largest object
$   @ez:seg_gauss.com	     		'aligned_filename' 'tmp_filename' 'ipl_lower0' 'ipl_upper0' 'ipl_sigma0' 'ipl_support0' 127
$   @ez:complab.com	         		'tmp_filename' 'seg_filename' 1 1 127
$
$! 3D rendering and TIF
$   @ez:get_aim_info                'seg_filename' scan
$   uct_3d_batch 					'preset_filename' 'seg_filename' 'tif0_filename'
$   copy/log 						'tif0_filename' 'tif_dir''scan__samp_namet'_seg.TIF 
$   copy/log 						'tif0_filename' 'tif_dir''scan__samp_no'_'scan__meas_no'_seg0.TIF 
$
$! Finish:
$   del 'tmp_filename';*
$   purge/log 'location'
$!
$ say "  "
$ say "!! EZV6_UTKA_ALIGN_AND_XRAY.COM: completed"
$ say "=========================================================="
$ exit