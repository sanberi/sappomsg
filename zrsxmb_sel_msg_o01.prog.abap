*----------------------------------------------------------------------*
* INCLUDE RSXMB_SEL_MSG_O01
*----------------------------------------------------------------------*
*----------------------------------------------------------------------*
*   Module  PBO_100  OUTPUT
*----------------------------------------------------------------------*
*   1. fill the legend table
*   2. create the application object
*
*   This processing is only used for the first time.
*   All user driven actions will be handled directly
*----------------------------------------------------------------------*
module pbo_100 output.

  if gv_init is initial.

    gv_init = 'X'.

*    CALL METHOD g_application->create_list.
    call method g_application->set_focus.

  endif.
  if g_lms_act = 1.
    set pf-status 'MAIN'.  "status with attribute icons
  else.
    set pf-status 'MAIN2'. "status without attribut icons
  endif.
  set titlebar  '001'.


endmodule.                             " PBO_100  OUTPUT
*&---------------------------------------------------------------------*
*&      Module  STATUS_0200  OUTPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
module status_0200 output.

  data: senddate_200   like sy-datum,
        sendtime_200   like sy-uzeit,
        exedate1_200   like sy-datum,
        exetime1_200   like sy-uzeit,
        exedate2_200   like sy-datum,
        exetime2_200   like sy-uzeit,
        statusdate_200 like sy-datum,
        statustime_200 like sy-uzeit,
        avg_runtime    type timestampl,
        status_icon    like icons-text.
*  DATA: icon_name(70).
  data: lt_mstat_attr_200 type sxmsmstat_attr_t,
        ls_mstat_attr_200 like line of lt_mstat_attr_200.

  clear: senddate_200, sendtime_200, exedate1_200, exetime1_200,
         exedate2_200, exetime2_200, statusdate_200, statustime_200.
  clear: sxmsphist.

  select * from sxmsphist client specified
    where mandt   = gs_msgtab_ext-mandt
    and   msgguid = gs_msgtab_ext-msgguid
    and   pid     = gs_msgtab_ext-pid.
    exit.
  endselect.


  if not ( sxmsphist-sendtst is initial ).
    convert time stamp sxmsphist-sendtst time zone sy-zonlo
      into date senddate_200 time sendtime_200.
  endif.
  if not ( sxmsphist-exestrttst is initial ).
    convert time stamp sxmsphist-exestrttst time zone sy-zonlo
      into date exedate1_200 time exetime1_200.
  endif.
  if not ( sxmsphist-exeendtst is initial ).
    convert time stamp sxmsphist-exeendtst time zone sy-zonlo
      into date exedate2_200 time exetime2_200.
  endif.
  if not ( sxmsphist-statustst is initial ).
    convert time stamp sxmsphist-statustst time zone sy-zonlo
      into date statusdate_200 time statustime_200.
  endif.
  avg_runtime = 0.
  if not ( sxmsphist-exeendtst  is initial ) and
     not ( sxmsphist-exestrttst is initial ).
    if sxmsphist-exeendtst ge sxmsphist-exestrttst.
*      avg_runtime = sxmsphist-exeendtst - sxmsphist-exestrttst.
      avg_runtime = cl_abap_tstmp=>subtract( tstmp1 = sxmsphist-exeendtst  tstmp2 = sxmsphist-exestrttst ).
    endif.
  endif.

* get status entries msgstate slection box
  if lt_mstat_attr_200[] is initial.
    call function 'SXMB_GET_STATUS_ATTRIBUTES'
      exporting
        im_icon_convert  = ' '
      importing
        ex_msgstate_attr = lt_mstat_attr_200
*      EXCEPTIONS
*        OTHERS           = 1.
    .
  endif.

  read table lt_mstat_attr_200 into ls_mstat_attr_200
    with key msgstate = sxmsphist-msgstate.
  if sy-subrc = 0.
    sxmsmstatt-msgtxt = ls_mstat_attr_200-msgtxt.
    status_icon = ls_mstat_attr_200-icon_id.
  else.
    clear sxmsmstatt-msgtxt.
    clear status_icon.
  endif.

*  CASE sxmsphist-msgstate.
*    WHEN cl_xms_persist=>co_stat_processed     OR
*         cl_xms_persist=>co_stat_archivable    OR
*         cl_xms_persist=>co_stat_deletable.
*      icon_name = icon_complete.
*    WHEN cl_xms_persist=>co_stat_error         OR
*         cl_xms_persist=>co_stat_error_pipe    OR
*         cl_xms_persist=>co_stat_error_send    OR
*         cl_xms_persist=>co_stat_error_appl    OR
*         cl_xms_persist=>co_stat_retry_end.
*      icon_name = icon_defect.
*    WHEN OTHERS.
*      icon_name = icon_space.
*  ENDCASE.
*
*  CALL FUNCTION 'ICON_CREATE'
*    EXPORTING
*      name                  = icon_name
*    IMPORTING
*      RESULT                = status_icon
**    EXCEPTIONS
**      icon_not_found        = 1
**      outputfield_too_short = 2
**      OTHERS                = 3.
*    .

  set pf-status 'HIST'.
  set titlebar 'H01'.

  loop at screen.
    if screen-name = 'TEXT012' or
       screen-name = 'AVG_RUNTIME'.
      if avg_runtime is initial.       " no runtime
        screen-invisible = '1'.
      else.
        screen-invisible = '0'.
      endif.
    endif.
    if screen-name = 'TEXT009' or
       screen-name = 'SXMSPHIST-RETRYCOUNT'.
      if sxmsphist-retrycount = 0.     " no retry
        screen-invisible = '1'.
      else.
        screen-invisible = '0'.
      endif.
    endif.
    if screen-name = 'TEXT011'      or
       screen-name = 'EXEDATE2_200' or
       screen-name = 'EXETIME2_200'.
      if exedate2_200 is initial.      " no end date
        screen-invisible = '1'.
      else.
        screen-invisible = '0'.
      endif.
    endif.
    if screen-name = 'TEXT008' or
       screen-name = 'SXMSPHIST-ERROROCCUR'.
      if sxmsphist-erroroccur = 'X'.   " error occurred
        screen-invisible = '0'.
      else.
        screen-invisible = '1'.
      endif.
    endif.
    if screen-name = 'TEXT005'        or
       screen-name = 'STATUSDATE_200' or
       screen-name = 'STATUSTIME_200'.
      if statusdate_200 is initial.    " status not set
        screen-invisible = '1'.
      else.
        screen-invisible = '0'.
      endif.
    endif.
    if screen-name = 'TEXT006' or
       screen-name = 'SXMSPHIST-MANUALSTAT'.
      if sxmsphist-manualstat = 'X'.   " status set manually
        screen-invisible = '0'.
      else.
        screen-invisible = '1'.
      endif.
    endif.
    modify screen.
  endloop.

endmodule.                 " STATUS_0200  OUTPUT
*&---------------------------------------------------------------------*
*&      Module  STATUS_0300  OUTPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
module STATUS_0300 output.

*  SET PF-STATUS 'xxxxxxxx'.
*  SET TITLEBAR 'xxx'.

endmodule.                 " STATUS_0300  OUTPUT
