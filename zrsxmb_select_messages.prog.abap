REPORT zrsxmb_select_messages.
*
*----------------------------------------------------------------------*
*
* report RSXMB_SELECT_MESSAGES can be started to get information about
* the persisted messages
*
* messages can be selected by various selection criteria such as
* - date and time
* - pipeline id
* - client
* alternatively the faulty messages can be selected
*
* the result is a list of all original messages which fulfill the
* selection criteria
* navigation to the message versions is also possible
*
*----------------------------------------------------------------------*

* global definitions
INCLUDE ZRSXMB_SEL_MSG_TOP.
*INCLUDE rsxmb_sel_msg_top.

* selection screen
INCLUDE ZRSXMB_SEL_MSG_SEL.
*INCLUDE rsxmb_sel_msg_sel.

* get application data
INCLUDE ZRSXMB_SEL_MSG_APPL.
*INCLUDE rsxmb_sel_msg_appl.

* get application 2 data
INCLUDE ZRSXMB_SEL_EV_APPL.
*INCLUDE rsxmb_sel_ev_appl.
* PBO module
INCLUDE ZRSXMB_SEL_MSG_O01.
*INCLUDE rsxmb_sel_msg_o01.

* PAI module
INCLUDE ZRSXMB_SEL_MSG_I01.
*INCLUDE rsxmb_sel_msg_i01.

*----------------------------------------------------------------------*
* initialization

INITIALIZATION.

* check authority "xmb administrator ?"
  CLEAR: gv_xmb_admin.
  AUTHORITY-CHECK OBJECT 'S_XMB_ADM'
           ID 'SXMBADM' FIELD 'X'.
  IF sy-subrc = 0.
    gv_xmb_admin = 'X'.
  ENDIF.

  tab3 = TEXT-s09.  "set the tab text for attribut search tab
* check if attributes ( lms) are active in the system
  GET PARAMETER ID 'SXMBMONATT' FIELD g_lms_user.
  CASE g_lms_user.
    WHEN 'X'. g_lms_act = 1.
    WHEN '-'. g_lms_act = 0.
    WHEN OTHERS. g_lms_act = 1.
  ENDCASE.

* import the selected tab
  IMPORT g_sel_tab FROM MEMORY ID 'RSXMB_SEL_MSG_SEL_TAB'.
  FREE MEMORY ID 'RSXMB_SEL_MSG_SEL_TAB'.

* selection of process view only on the integration server (BPM)
  CALL FUNCTION 'SXMB_GET_XMB_USE'
    IMPORTING
      central_xmb = gv_central.

* new authorization check
  DATA: l_allowed TYPE sxmsflag.
  CALL FUNCTION 'SXMB_MONI_CHECK_AUTHORITY'
    EXPORTING
      im_activity      = '03'
*     IM_ADDRESS       =
    IMPORTING
      ex_authority     = l_allowed
    EXCEPTIONS
      invalid_activity = 1
      OTHERS           = 2.
  IF sy-subrc <> 0 OR l_allowed = if_xms_main_const=>co_false.
    MESSAGE i082(xms_adm).
    LEAVE PROGRAM.
  ENDIF.

* source contains all the source requests,
* only option 'EQ' and sign 'I' are allowed
  CLEAR: lt_opt_list.
  lt_opt_list-name        = 'ONLY_EQ'.
  lt_opt_list-options-eq  = 'X'.
  APPEND lt_opt_list TO ls_restriction-opt_list_tab.

  CLEAR: lt_ass.
  lt_ass-kind             = 'S'.
  lt_ass-name             = 'MSGGUID'.
  lt_ass-sg_main          = 'I'.
  lt_ass-op_main          = 'ONLY_EQ'.
  APPEND lt_ass TO ls_restriction-ass_tab.

  CALL FUNCTION 'SELECT_OPTIONS_RESTRICT'
    EXPORTING
      restriction = ls_restriction.
* create the object for access to persist layer
  CREATE OBJECT persist.
  IF exetime IS INITIAL.
    exedate = sy-datlo.
    IF sy-timlo < 010000.
      exedate = exedate - 00000001.
    ENDIF.
    exetime = sy-timlo - 003600.
  ENDIF.
  IF exe2date IS INITIAL.
    exe2date = sy-datlo + 00000001.
  ENDIF.
* get names of pipeline elements
  SELECT * FROM sxmsplelt
   INTO TABLE gt_plelt.                                 "#EC CI_GENBUFF
* set drop down listbox for status selection
* (the default listbox over the search-help SXMS_MSTAT_SEL displays '0'
*  as initial value in display mode because of NUMC type of MSGSTATE)
  DATA: lv_vrm_id     TYPE vrm_id,
        lt_vrm_values TYPE vrm_values,
        ls_vrm_values LIKE LINE OF gt_vrm_values.

  DATA: lt_mstat_attr TYPE sxmsmstat_attr_t,
        ls_mstat_attr LIKE LINE OF lt_mstat_attr.

* get status entries msgstate slection box
  CALL FUNCTION 'SXMB_GET_STATUS_ATTRIBUTES'
    EXPORTING
      im_icon_convert  = ' '
    IMPORTING
      ex_msgstate_attr = lt_mstat_attr.

* no status values for WS messages as of 7.40
  DELETE lt_mstat_attr WHERE runtime_type EQ 'W'.
  LOOP AT lt_mstat_attr INTO ls_mstat_attr
                        WHERE no_sel IS INITIAL.
    ls_vrm_values-key  = ls_mstat_attr-msgstate.
    ls_vrm_values-text = ls_mstat_attr-msgtxt.
    APPEND ls_vrm_values TO lt_vrm_values.
  ENDLOOP.

* update dialox box
  lv_vrm_id = 'MSGSTATE'.
  CALL FUNCTION 'VRM_SET_VALUES'
    EXPORTING
      id     = lv_vrm_id
      values = lt_vrm_values.



*----------------------------------------------------------------------*
* selection screen
AT SELECTION-SCREEN OUTPUT.
*
  DATA lt_errlabel_txt TYPE cl_sxmb_agg_errlabel=>tt_aggerrlabel_txt.
  DATA ls_errlabel_txt LIKE LINE OF lt_errlabel_txt.
  CLEAR errlbl_t.
  TRY.
      cl_sxmb_agg_errlabel=>get_errlabel_attributes(
        EXPORTING iv_errlabelid = errlabel
        IMPORTING et_errlabel_txt = lt_errlabel_txt ).
      READ TABLE lt_errlabel_txt INDEX 1 INTO ls_errlabel_txt.
      IF sy-subrc = 0.
        errlbl_t = ls_errlabel_txt-errlabeltxt.
      ENDIF.
    CATCH cx_sxmb_agg_errlabel.
      CLEAR lt_errlabel_txt.
  ENDTRY.

  LOOP AT SCREEN.
    IF screen-name = 'TAB3'.  " if attribute search tab is given
      IF g_lms_act = 0.  "check if lms search is active
        screen-active = '0'.  "No, deactivate the tab visibility
      ELSE.
        screen-active = '1'.  "Yes, activate the tab visibility
      ENDIF.
      MODIFY SCREEN.
    ENDIF.
  ENDLOOP.

  IF g_sel_tab = '''EXTD'''.
    tabstrip_tabstrip-activetab = g_sel_tab.
    tabstrip-dynnr = '0750'.
  ELSEIF g_sel_tab = '''STRD'''.
    tabstrip_tabstrip-activetab = g_sel_tab.
    tabstrip-dynnr = '0500'.
  ELSEIF g_sel_tab = '''ATTR'''.
    tabstrip_tabstrip-activetab = g_sel_tab.
    tabstrip-dynnr = '0625'.
  ENDIF.

  IF gv_xmb_admin = space.
    LOOP AT SCREEN.
      IF screen-name = 'CLIENT'.
        screen-input = '0'.
        MODIFY SCREEN.
      ENDIF.
    ENDLOOP.
  ENDIF.

  IF abap_false = cl_system_client_check=>is_system_client( ).
*   If the current client is NOT a system client:
*   Do not let users change the default value for client = sy-mandt
    LOOP AT SCREEN.
      IF screen-name = 'CLIENT'.
        screen-input = '0'.
        MODIFY SCREEN.
      ENDIF.
    ENDLOOP.
    client = sy-mandt.
  ENDIF.

  IF NOT gv_reset_stat IS INITIAL.
    CLEAR msgstate.
    CLEAR gv_reset_stat.
  ENDIF.

* screen modif for status/statustype selection
  LOOP AT SCREEN.
    IF screen-name = 'MSGSTATE' AND selstat IS INITIAL.
      screen-input = '0'.
      MODIFY SCREEN.
    ENDIF.
    IF screen-name = 'STATTYPE' AND selstype IS INITIAL.
      screen-input = '0'.
      MODIFY SCREEN.
    ENDIF.
* selection of process view only on integration server (BPM)
    IF gv_central <> 'X'.
      CASE screen-name.
        WHEN '%BV00000_BLOCK_1000'.
          screen-invisible = '1'.
          MODIFY SCREEN.
        WHEN 'DEFAULT'.
          screen-invisible = '1'.
          MODIFY SCREEN.
        WHEN '%F%_S003_1000'.
          screen-invisible = '1'.
          MODIFY SCREEN.
        WHEN 'PROCESS'.
          screen-invisible = '1'.
          MODIFY SCREEN.
        WHEN '%F%_S005_1000'.
          screen-invisible = '1'.
          MODIFY SCREEN.
      ENDCASE.
    ENDIF.

    IF screen-name = 'ADPTTPIN'.
      IF process = 'X'.
        CLEAR adpttpin.
        screen-input = '0'.
        MODIFY SCREEN.
      ELSE.
        screen-input = '1'.
        MODIFY SCREEN.
      ENDIF.
    ENDIF.
    IF screen-name = 'ADAPTTYP'.
      IF process = 'X'.
        CLEAR adapttyp.
        screen-input = '0'.
        MODIFY SCREEN.
      ELSE.
        screen-input = '1'.
        MODIFY SCREEN.
      ENDIF.
    ENDIF.
  ENDLOOP.

*----------------------------------------------------------------------*
* selection screen
AT SELECTION-SCREEN.

  ok_code = sy-ucomm.

* remember the selected tab
  IF sy-ucomm = '''EXTD''' OR sy-ucomm = '''STRD''' OR sy-ucomm = '''ATTR'''.
    g_sel_tab = sy-ucomm.
  ENDIF.
*----------------------------------------------------------------------*
* execute after selection
START-OF-SELECTION.

* EXE timestamp (UTC) supplied: Convert to date/time in local user timezone:
  IF exets IS NOT INITIAL.
    CONVERT TIME STAMP exets TIME ZONE sy-zonlo
       INTO DATE exedate TIME exetime.
  ENDIF.
* EXE TO timestamp (UTC) supplied: Convert to date/time in local user timezone:
  IF exe2ts IS NOT INITIAL.
    CONVERT TIME STAMP exe2ts TIME ZONE sy-zonlo
       INTO DATE exe2date TIME exe2time.
  ENDIF.

* SEND timestamp (UTC) supplied: Convert to date/time in local user timezone:
  IF sendts IS NOT INITIAL.
    CONVERT TIME STAMP sendts TIME ZONE sy-zonlo
       INTO DATE senddate TIME sendtime.
  ENDIF.

* SND timestamp (UTC) supplied: Convert to date/time in local user timezone:
  IF snd2ts IS NOT INITIAL.
    CONVERT TIME STAMP snd2ts TIME ZONE sy-zonlo
       INTO DATE snd2date TIME snd2time.
  ENDIF.

  IF ( exedate IS INITIAL AND msgguid IS INITIAL ).
    MESSAGE i112(xms_adm) DISPLAY LIKE 'E'.
    EXIT.
  ELSEIF exetime = '' OR exetime IS INITIAL.
    exetime = '000000'.
  ENDIF.
  IF lines <= 0.
    " set lines to default value 200
    lines = 200.
  ENDIF.
* which docu to be displayed ?
  display_docu = 'XMB_SELECT_MSG'.
* which perspective is selected (BPM)
  IF process = 'X'.
    g_view = c_process_view.
    CLEAR adapttyp.
    CLEAR adpttpin.
  ELSE.
    g_view = c_default_view.
  ENDIF.
* create the application object
  CREATE OBJECT g_application
    EXPORTING
      view = g_view.
*  create object g_app_event.
* any message found?
  READ TABLE gt_msgtab_ext INDEX 1
    TRANSPORTING NO FIELDS.
  IF sy-subrc = 0.
    CALL SCREEN 100.
  ENDIF.

*----------------------------------------------------------------------*
