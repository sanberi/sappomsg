*REPORT rsxmb_select_messages.

*----------------------------------------------------------------------*
* global definitions
*----------------------------------------------------------------------*

TABLES: sxmsphist, sxmsmstatt.
TABLES: sscrfields.
INCLUDE <icon>.

TYPE-POOLS: sscr, vrm.

TYPES: BEGIN OF queue_s,
         queueint TYPE trfcqnam,
       END OF  queue_s.
TYPES queue_t TYPE STANDARD TABLE OF queue_s.

TYPES sxmsmguid_rt TYPE RANGE OF sxmsmguid.
TYPES sxmsmguid_rs TYPE LINE OF  sxmsmguid_rt.

CLASS: lcl_application DEFINITION DEFERRED.
CLASS: cl_xms_main     DEFINITION LOAD.
CLASS: lcl_app_event   DEFINITION DEFERRED.
* ---
DATA:
   g_application          TYPE REF TO lcl_application
 , g_app_event            TYPE REF TO lcl_app_event
 , persist                TYPE REF TO cl_xms_persist
 , oref                   TYPE REF TO cx_xms_syserr_persist
 , main                   TYPE REF TO cl_xms_main
 , g_custom_container     TYPE REF TO cl_gui_custom_container
 , g_custom_app2          TYPE REF TO cl_gui_custom_container
 .
* ---
* structures
DATA: gt_msgtab              TYPE sxmsmsgtab.
DATA: gs_msgtab_ext          TYPE zsxmsmsgdsp.
DATA: gt_msgtab_ext          TYPE STANDARD TABLE OF zsxmsmsgdsp.
DATA: gs_eoref_int           TYPE sxmseoints.
DATA: gs_adapter             TYPE sxmsadapts.
DATA: gt_adapter             TYPE sxmsadaptt.
DATA: gt_eoref_int           TYPE sxmseointt.
DATA: gs_eoref_out           TYPE sxmseoouts.
DATA: gt_eoref_out           TYPE sxmseooutt.
DATA: gs_verstab             TYPE sxmsvlst.
DATA: gt_verstab             TYPE sxmsvtab.
DATA: gs_plelt               TYPE sxmsplelt.
DATA: gt_plelt               TYPE STANDARD TABLE OF sxmsplelt.
DATA: gv_msgguid             TYPE sxmsmguid.
DATA: imsgguid(36)           TYPE c.
DATA: gt_ui_func             TYPE STANDARD TABLE OF ui_func.
DATA: gs_ui_func             TYPE ui_func.
DATA: sel_t                  TYPE STANDARD TABLE OF rsparams.
DATA: gt_state_success       TYPE sxmspmstat_tab.
DATA: gt_error_label_table   TYPE STANDARD TABLE OF sxmsaggerrlbltxt.

* legend
TYPES: gt_legend_type TYPE TABLE OF sinleg.

* select options for msgguid
TYPES: BEGIN OF gt_msgguid_sel,
         sign(1),
         option(2),
         low(36)   TYPE c,
         high(36)  TYPE c,
       END OF gt_msgguid_sel.

* sccr
DATA: ls_restriction TYPE sscr_restrict,
      lt_opt_list    TYPE sscr_opt_list,
      lt_ass         TYPE sscr_ass.

* dilaog box entries for status selection
DATA: gt_vrm_values TYPE vrm_values.

* temporary fields
DATA: zw_exedate  TYPE sy-datum,
      zw_exetime  TYPE sy-uzeit,
      zw_senddate TYPE sy-datum,
      zw_sendtime TYPE sy-uzeit,
      zw_initdate TYPE sy-datum,
      zw_inittime TYPE sy-uzeit.
DATA: text                   TYPE string.
DATA: display_docu           TYPE dokil-object.
DATA: line_no                TYPE lvc_s_roid-row_id.
DATA: gs_row_no   TYPE lvc_s_roid,
      gs_row_info TYPE lvc_s_row,
      gs_col_info TYPE lvc_s_col.
DATA: init_vers,
      gv_init,
      gv_reset_stat,
      gv_xmb_admin.
DATA: ok_code                TYPE sy-ucomm.


*constants
CONSTANTS: msg_compare VALUE 'C',
           msg_display VALUE 'D'.

****************************************************************
*implementation process view (BPM)
CONSTANTS: c_process_view VALUE 'P',
           c_default_view VALUE space.
DATA: g_view(1) TYPE c VALUE c_default_view.
TYPES: BEGIN OF processed_msg,
         msgguid TYPE sxmsmguid, "LIKE sxmsmsgdsp-msgguid,
       END OF processed_msg.
DATA: gs_processed_msg TYPE processed_msg,
      gt_processed_msg TYPE TABLE OF processed_msg.
* BPM perspective only available on integration server
DATA: gv_central TYPE char1.

* handling of selected tab
DATA: g_sel_tab TYPE sy-ucomm.
* handling of lms attribute search tab and GUI status
DATA g_lms_act TYPE int4.
DATA g_lms_user TYPE c.
DATA xi TYPE TABLE OF sxms_lms_ns_conf.
****************************************************************
