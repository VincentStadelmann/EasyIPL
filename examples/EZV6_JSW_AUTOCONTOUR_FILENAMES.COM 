$ say "=========================================================="
$ say "!!   EZV6_GPW_FILENAMES.COM   "
$ say "!!   2018.03.15 V. Stadelmann      "
$ say "=========================================================="
$!
$ if ("''location'" .eqs. "") then goto terminate
$ if ("''filename'" .eqs. "") then goto terminate
$
$! General images
$   isq_filename      :==  'location''filename'.isq
$   aim_filename      :==  'location''filename'.aim
$   seg_filename      :==  'location''filename'_seg.aim
$   seg1_filename     :==  'location''filename'_seg1.aim
$   seg2_filename     :==  'location''filename'_seg2.aim
$   epi_filename      :==  'location''filename'_epiphysis.aim
$   met_filename      :==  'location''filename'_metaphysis.aim
$   bone_filename     :==  'location''filename'_bone.aim
$   tmp_filename      :==  'location''filename'_tmp.aim 
$   tif_filename      :==  'location''filename'_gpw.tif 
$
$! Masks (AIM equiv. of GOBJ)
$   bone_mask         :==  'location''filename'_bone.aim
$   epi_mask          :==  'location''filename'_epi.aim
$   met_mask          :==  'location''filename'_met.aim
$   close_mask        :==  'location''filename'_close.aim
$   gp_mask           :==  'location''filename'_gp.aim
$
$! GOBJs:
$   org_gobj          :==  'location''filename'.gobj
$   tmp_gobj          :==  'location''filename'_tmp.gobj
$   epi_gobj          :==  'location''filename'_epi.gobj
$   met_gobj          :==  'location''filename'_met.gobj
$   bone_gobj         :==  'location''filename'_bone.gobj
$   close_gobj        :==  'location''filename'_close.gobj
$   gp_gobj           :==  'location''filename'_gp.gobj
$
$! Morpho & histo
$   gp_dt             :==  'location''filename'_gpdt.aim
$   gp_histo          :==  'location''filename'_gp.txt
$
$! Results, templates, presets...
$   results_template   :==  uu:uct_3d_list_gpw.txt
$   report_template    :==  uu:report_gpw_one_image_tiff.ps
$   preset3d_filename  :==  uu:3d_preset_gpw.dat
$   results_filename   :==  uct_results:uct_list_3dlog_'eval_projectt'.txt
$
$! Log file:
$   process_log 	  :==  'location''filename'_gpw.log
$
$   sh sym *_filename
$   sh sym *_gobj
$   sh sym *_mask
$   sh sym *_histo
$   sh sym *_dt
$
$ say "!! EZV6_GPW_FILENAMES.COM: completed"
$ say "=========================================================="
$ exit
$ terminate:
$ say "!! ERROR: filename or location undefined. "
$ exit
