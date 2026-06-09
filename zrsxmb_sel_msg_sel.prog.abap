*----------------------------------------------------------------------*
* INCLUDE RSXMB_SEL_MSG_SEL
*----------------------------------------------------------------------*

* view mode (BPM)
SELECTION-SCREEN BEGIN OF BLOCK viewmode
  WITH FRAME
  TITLE TEXT-v00.
  SELECTION-SCREEN BEGIN OF LINE.
    PARAMETERS: default RADIOBUTTON GROUP view
                         USER-COMMAND view
                         DEFAULT 'X'.
    SELECTION-SCREEN COMMENT (20) FOR FIELD default.
    PARAMETERS: process RADIOBUTTON GROUP view.
    SELECTION-SCREEN COMMENT (20) FOR FIELD process.
    SELECTION-SCREEN COMMENT (25) FOR FIELD lines.
    PARAMETERS: lines(06) TYPE n DEFAULT 200.
  SELECTION-SCREEN END OF LINE.

SELECTION-SCREEN END OF BLOCK viewmode.

* selection mode
SELECTION-SCREEN BEGIN OF BLOCK selmode
  WITH FRAME
  TITLE TEXT-s00.
*parameters: seldata radiobutton group sel.

*selection-screen begin of line.
*parameters: selerr  radiobutton group sel.
*selection-screen comment (31) for field selerr.
*selection-screen comment 45(30) for field pidack.
*parameters: pidack as checkbox default space.
*selection-screen end of line.
*
*parameters: seldiff radiobutton group sel.

* --------- alter Stand
*SELECTION-SCREEN SKIP 1.
*SELECTION-SCREEN BEGIN OF LINE.
*SELECTION-SCREEN COMMENT (12) FOR FIELD stattype.
*PARAMETERS: stattype TYPE sxmspmstat_type
*                     AS LISTBOX VISIBLE LENGTH 25
*                     USER-COMMAND STATTYPE_SEL.
*SELECTION-SCREEN COMMENT 45(10) FOR FIELD msgstate.
*PARAMETERS: msgstate LIKE sxmsmstat_attr-msgstate
*                     AS LISTBOX VISIBLE LENGTH 40.
*SELECTION-SCREEN END OF LINE.
*
*PARAMETERS: pidack AS CHECKBOX DEFAULT space.
* --------- alter Stand

  SELECTION-SCREEN BEGIN OF LINE.
    PARAMETERS: selstype RADIOBUTTON GROUP stat
                         USER-COMMAND statsel_change
                         DEFAULT 'X'.
    SELECTION-SCREEN COMMENT (20) FOR FIELD selstype.
    PARAMETERS: stattype TYPE sxmspmstat_type
                         AS LISTBOX VISIBLE LENGTH 40
                         USER-COMMAND stattype_sel.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    PARAMETERS: selstat RADIOBUTTON GROUP stat.
    SELECTION-SCREEN COMMENT (20) FOR FIELD selstat.
    PARAMETERS: msgstate(03) TYPE c " LIKE sxmsmstat_attr-msgstate
                         AS LISTBOX VISIBLE LENGTH 40.
  SELECTION-SCREEN END OF LINE.

*-------------

SELECTION-SCREEN END OF BLOCK selmode.

SELECTION-SCREEN BEGIN OF TABBED BLOCK tabstrip FOR 24 LINES.
  SELECTION-SCREEN TAB (30) TEXT-s10 USER-COMMAND 'STRD' DEFAULT SCREEN 0500.
  SELECTION-SCREEN TAB (30) TEXT-s11 USER-COMMAND 'EXTD' DEFAULT SCREEN 0750.
*selection-screen tab (50) text-s09 user-command 'ATTR' default screen 0625.
  SELECTION-SCREEN TAB (50) tab3 USER-COMMAND 'ATTR' DEFAULT SCREEN 0625.
SELECTION-SCREEN END OF BLOCK tabstrip.


* Standard selection criteria
SELECTION-SCREEN BEGIN OF SCREEN 0500 AS SUBSCREEN.

* time selection (execution time)
  SELECTION-SCREEN BEGIN OF BLOCK date_sel
    WITH FRAME
    TITLE TEXT-s01.

    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (29) TEXT-cm7 FOR FIELD exedate.
      PARAMETERS: exedate TYPE sy-datum.
      SELECTION-SCREEN COMMENT 44(2) TEXT-cm9 FOR FIELD exetime.
      PARAMETERS: exetime  TYPE sy-uzeit.
    SELECTION-SCREEN END OF LINE.
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (29) TEXT-cm8 FOR FIELD exe2date.
      PARAMETERS: exe2date  TYPE sy-datum.
      SELECTION-SCREEN COMMENT 44(2) TEXT-cm9 FOR FIELD exe2time.
      PARAMETERS: exe2time  TYPE sy-uzeit.
    SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN END OF BLOCK date_sel.

* select XML messages by sender-/receiver-BS
*SELECTION-SCREEN BEGIN OF BLOCK bs_sel
*                 WITH FRAME
*                 TITLE text-s08.

* customer selection
  SELECTION-SCREEN BEGIN OF BLOCK customer_sel
    WITH FRAME
    TITLE TEXT-z99.
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (29) FOR FIELD zifrnam.
      PARAMETERS: zifrnam TYPE sproxdat-ifr_name.
    SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN END OF BLOCK customer_sel.

* sender selection
  SELECTION-SCREEN BEGIN OF BLOCK sender_sel
    WITH FRAME
    TITLE TEXT-s14.

    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (29) FOR FIELD sndrprty.
      PARAMETERS: sndrprty TYPE ssximoni_address-party.
    SELECTION-SCREEN END OF LINE.
* party type and agency not necessary (they are always the same)
*SELECTION-SCREEN BEGIN OF LINE.
*SELECTION-SCREEN COMMENT (29) FOR FIELD sndprtty.
*PARAMETERS: sndprtty TYPE ssximoni_address-party_type.
*SELECTION-SCREEN END OF LINE.
*SELECTION-SCREEN BEGIN OF LINE.
*SELECTION-SCREEN COMMENT (29) FOR FIELD sndprtag.
*PARAMETERS: sndprtag TYPE ssximoni_address-party_agency.
*SELECTION-SCREEN END OF LINE.
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (29) FOR FIELD sndrbs.
      PARAMETERS: sndrbs TYPE ssximoni_address-service.
    SELECTION-SCREEN END OF LINE.
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (29) FOR FIELD oifname.
      PARAMETERS: oifname LIKE sxmsitf-itfnameo.
    SELECTION-SCREEN END OF LINE.
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (29) FOR FIELD oifns.
      PARAMETERS: oifns LIKE sxmsitf-itfnso.
    SELECTION-SCREEN END OF LINE.
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (29) FOR FIELD ooperat.
      PARAMETERS: ooperat TYPE ssximoni_address-operation.
    SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN END OF BLOCK sender_sel.

* receiver selection
  SELECTION-SCREEN BEGIN OF BLOCK receiver_sel
    WITH FRAME
    TITLE TEXT-s15.

    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (29) FOR FIELD rcvrprty.
      PARAMETERS: rcvrprty TYPE ssximoni_address-party.
    SELECTION-SCREEN END OF LINE.
* party type and agency not necessary (they are always the same)
*SELECTION-SCREEN BEGIN OF LINE.
*SELECTION-SCREEN COMMENT (29) FOR FIELD rcvprtty.
*PARAMETERS: rcvprtty TYPE ssximoni_address-party_type.
*SELECTION-SCREEN END OF LINE.
*SELECTION-SCREEN BEGIN OF LINE.
*SELECTION-SCREEN COMMENT (29) FOR FIELD rcvprtag.
*PARAMETERS: rcvprtag TYPE ssximoni_address-party_agency.
*SELECTION-SCREEN END OF LINE.
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (29) FOR FIELD rcvrbs.
      PARAMETERS: rcvrbs TYPE ssximoni_address-service.
    SELECTION-SCREEN END OF LINE.
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (29) FOR FIELD iifname.
      PARAMETERS: iifname LIKE sxmsitf-itfnamei.
    SELECTION-SCREEN END OF LINE.
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (29) FOR FIELD iifns.
      PARAMETERS: iifns LIKE sxmsitf-itfnsi.
    SELECTION-SCREEN END OF LINE.
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (29) FOR FIELD ioperat.
      PARAMETERS: ioperat TYPE ssximoni_address-operation.
    SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN END OF BLOCK receiver_sel.

*SELECTION-SCREEN END OF BLOCK bs_sel.

SELECTION-SCREEN END OF SCREEN 0500.

* Extended selection criteria
SELECTION-SCREEN BEGIN OF SCREEN 0750 AS SUBSCREEN.
*selection-screen begin of block seldata_extend
*                 with frame
*                 title text-s11.

* selection by message guid
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT (27) FOR FIELD msgguid.
    SELECT-OPTIONS:  msgguid FOR imsgguid NO INTERVALS.
  SELECTION-SCREEN END OF LINE.
  PARAMETERS: lifecycl DEFAULT space NO-DISPLAY.
  PARAMETERS: ev_chlds DEFAULT space NO-DISPLAY.
  SELECTION-SCREEN SKIP 1.

* selection by message guid
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT (30) FOR FIELD msgtype.
    PARAMETERS: msgtype TYPE sxmspmtype.
  SELECTION-SCREEN END OF LINE.

* time selection (sending time)
  SELECTION-SCREEN BEGIN OF BLOCK date_sel2.
*                 WITH FRAME
*                 TITLE text-s01.

    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (30) TEXT-cm5 FOR FIELD senddate.
      PARAMETERS: senddate  TYPE sy-datum.
      SELECTION-SCREEN COMMENT 45(2) TEXT-cm9 FOR FIELD sendtime.
      PARAMETERS: sendtime  TYPE sy-uzeit.
    SELECTION-SCREEN END OF LINE.
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (30) TEXT-cm6 FOR FIELD snd2date.
      PARAMETERS: snd2date  TYPE sy-datum.
      SELECTION-SCREEN COMMENT 45(2) TEXT-cm9 FOR FIELD snd2time.
      PARAMETERS: snd2time  TYPE sy-uzeit.
    SELECTION-SCREEN END OF LINE.

    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (30) TEXT-cr1 FOR FIELD initdate.
      PARAMETERS: initdate  TYPE sy-datum.
      SELECTION-SCREEN COMMENT 45(2) TEXT-cm9 FOR FIELD inittime.
      PARAMETERS: inittime  TYPE sy-uzeit.
    SELECTION-SCREEN END OF LINE.
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (30) TEXT-cr2 FOR FIELD ini2date.
      PARAMETERS: ini2date  TYPE sy-datum.
      SELECTION-SCREEN COMMENT 45(2) TEXT-cm9 FOR FIELD ini2time.
      PARAMETERS: ini2time  TYPE sy-uzeit.
    SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN END OF BLOCK date_sel2.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT (30) FOR FIELD pid.
    PARAMETERS: pid  TYPE sxmspidsel VISIBLE LENGTH 24.
  SELECTION-SCREEN END OF LINE.

* selection by error area/code
  SELECTION-SCREEN BEGIN OF BLOCK error_sel.
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (30) FOR FIELD errcat.
      PARAMETERS: errcat TYPE sxms_err-errcat.
    SELECTION-SCREEN END OF LINE.
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (30) FOR FIELD errcode.
      PARAMETERS: errcode TYPE sxms_err-errcode.
    SELECTION-SCREEN END OF LINE.

    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (30) FOR FIELD errlabel.
      PARAMETERS: errlabel TYPE sxmserrlabelid VALUE CHECK.
      SELECTION-SCREEN COMMENT (81) errlbl_t.
    SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN END OF BLOCK error_sel.


* selection by client/user
  SELECTION-SCREEN BEGIN OF BLOCK client_sel.
*                 WITH FRAME
*                 TITLE text-s03.

    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (30) FOR FIELD client.
      PARAMETERS: client    LIKE t000-mandt VALUE CHECK.
      SELECTION-SCREEN COMMENT 60(20) FOR FIELD user.
      PARAMETERS: user      LIKE sy-uname MATCHCODE OBJECT sxms_user_sh.
    SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN END OF BLOCK client_sel.

* adapter selection
  SELECTION-SCREEN BEGIN OF BLOCK adapt_sel.
*                 WITH FRAME
*                 TITLE text-s07.

    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (30) FOR FIELD adpttpin.
      PARAMETERS: adpttpin TYPE sxmsadptype.
      SELECTION-SCREEN COMMENT 60(20) FOR FIELD adapttyp.
      PARAMETERS: adapttyp TYPE sxmsadptype.
    SELECTION-SCREEN END OF LINE.

*Selection fields for IDoc search.
*if sy-uname eq ''.
*  selection-screen begin of line.
*  selection-screen comment (30) for field idocnum.
*  select-options idocnum for (EDI_DOCNUM) no intervals.
*  selection-screen end of line.
*
*  selection-screen begin of line.
*  selection-screen comment (30) for field idoctype.
*  select-options idoctype for (EDI4IDOCTP) no intervals.
*  selection-screen end of line.
*endif.

    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (30) FOR FIELD adaptsta.
      PARAMETERS: adaptsta  LIKE sxmspmast-adapt_stat
                            AS LISTBOX VISIBLE LENGTH 61.
    SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN END OF BLOCK adapt_sel.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT (30) FOR FIELD queue.
    PARAMETERS: queue TYPE trfcqnam VISIBLE LENGTH 24.
  SELECTION-SCREEN END OF LINE.



* checkbox with acknowledgment-messages
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT (30) FOR FIELD pidack.
    PARAMETERS: pidack AS CHECKBOX DEFAULT space.
  SELECTION-SCREEN END OF LINE.

SELECTION-SCREEN END OF SCREEN 0750.
* Lean Message Search
SELECTION-SCREEN BEGIN OF SCREEN 0625 AS SUBSCREEN.
  SELECTION-SCREEN BEGIN OF BLOCK lms_sel.
* logical operator
    SELECTION-SCREEN BEGIN OF LINE.
      PARAMETERS: opa TYPE c RADIOBUTTON GROUP logo.
      SELECTION-SCREEN COMMENT (32) TEXT-op1 FOR FIELD opa.
      PARAMETERS: opo TYPE c RADIOBUTTON GROUP logo.
      SELECTION-SCREEN COMMENT (32) TEXT-op2 FOR FIELD opo.
    SELECTION-SCREEN END OF LINE.
    SELECTION-SCREEN SKIP 2.
* first attribute
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (10) TEXT-at0 FOR FIELD at1.
      PARAMETERS: at1 TYPE sxms_extr_name.
      SELECTION-SCREEN COMMENT 55(10) TEXT-vt0 FOR FIELD va1.
      PARAMETERS: va1 TYPE sxmsdvalue2.
    SELECTION-SCREEN END OF LINE.
* second attribute
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (10) TEXT-at0 FOR FIELD at2.
      PARAMETERS: at2 TYPE sxms_extr_name.
      SELECTION-SCREEN COMMENT 55(10) TEXT-vt0 FOR FIELD va2.
      PARAMETERS: va2 TYPE sxmsdvalue2.
    SELECTION-SCREEN END OF LINE.
* third attribute
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (10) TEXT-at0 FOR FIELD at3.
      PARAMETERS: at3 TYPE sxms_extr_name.
      SELECTION-SCREEN COMMENT 55(10) TEXT-vt0 FOR FIELD va3.
      PARAMETERS: va3 TYPE sxmsdvalue2.
    SELECTION-SCREEN END OF LINE.
* fourth attribute
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (10) TEXT-at0 FOR FIELD at4.
      PARAMETERS: at4 TYPE sxms_extr_name.
      SELECTION-SCREEN COMMENT 55(10) TEXT-vt0 FOR FIELD va4.
      PARAMETERS: va4 TYPE sxmsdvalue2.
    SELECTION-SCREEN END OF LINE.
* fifth attribute
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (10) TEXT-at0 FOR FIELD at5.
      PARAMETERS: at5 TYPE sxms_extr_name.
      SELECTION-SCREEN COMMENT 55(10) TEXT-vt0 FOR FIELD va5.
      PARAMETERS: va5 TYPE sxmsdvalue2.
    SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN END OF BLOCK lms_sel.
SELECTION-SCREEN END OF SCREEN 0625.
* End of Lean Message Search


****************************************************************************
* Selection screen targeted to invoke Message search from extern using
* HTML Gui over ITS (It is not intended to use this screen directly online!)
* 1) Date/Time as UTC Timestamp
* 2) Status Selection with "External Status Group" only - SXMS_AGG_STATUS_GROUP
* 3) Selection parameters on one screen - NO TABS!
SELECTION-SCREEN BEGIN OF SCREEN 2000.
  SELECTION-SCREEN INCLUDE PARAMETERS lines.

  SELECTION-SCREEN BEGIN OF BLOCK status_sel
    WITH FRAME
    TITLE TEXT-s00.

    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (29) FOR FIELD extgroup.
      PARAMETERS: extgroup TYPE sxms_agg_status_group VALUE CHECK.
    SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN END OF BLOCK status_sel.

* time selection (execution time)
  SELECTION-SCREEN BEGIN OF BLOCK ts_sel
    WITH FRAME
    TITLE TEXT-s91.
    SELECTION-SCREEN BEGIN OF LINE.
*   timezone is parameter from SolMan, which contains time zone of SolMan
*   it serves to convert the date/time for initial selection screen to local values
      SELECTION-SCREEN COMMENT (29) TEXT-cmc FOR FIELD exets.
      PARAMETERS: exets  TYPE timestamp.
    SELECTION-SCREEN END OF LINE.
    SELECTION-SCREEN BEGIN OF LINE.
      SELECTION-SCREEN COMMENT (29) TEXT-cmd FOR FIELD exe2ts.
      PARAMETERS: exe2ts  TYPE timestamp.
    SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN END OF BLOCK ts_sel.

  SELECTION-SCREEN INCLUDE BLOCKS sender_sel.
  SELECTION-SCREEN INCLUDE BLOCKS receiver_sel.

  SELECTION-SCREEN BEGIN OF BLOCK ext_adv_sel
    WITH FRAME
    TITLE TEXT-s11.
*   selection by message guid
    SELECTION-SCREEN INCLUDE SELECT-OPTIONS msgguid.
*???parameters msgguids TYPE string.
    SELECTION-SCREEN SKIP 1.

*   selection by message type
    SELECTION-SCREEN INCLUDE PARAMETERS msgtype.

*   time selection (sending time)
    SELECTION-SCREEN BEGIN OF BLOCK ts_sel2.
      SELECTION-SCREEN BEGIN OF LINE.
        SELECTION-SCREEN COMMENT (31) TEXT-cma FOR FIELD sendts.
        PARAMETERS: sendts  TYPE timestamp.
      SELECTION-SCREEN END OF LINE.
      SELECTION-SCREEN BEGIN OF LINE.
        SELECTION-SCREEN COMMENT (31) TEXT-cmb FOR FIELD snd2ts.
        PARAMETERS: snd2ts  TYPE timestamp.
      SELECTION-SCREEN END OF LINE.
    SELECTION-SCREEN END OF BLOCK ts_sel2.

    SELECTION-SCREEN INCLUDE PARAMETERS: pid.

    SELECTION-SCREEN INCLUDE BLOCKS: error_sel, client_sel, adapt_sel.

    SELECTION-SCREEN INCLUDE PARAMETERS: queue, pidack.

  SELECTION-SCREEN END OF BLOCK ext_adv_sel.

  SELECTION-SCREEN BEGIN OF BLOCK ext_lms_sel
    WITH FRAME
    TITLE TEXT-s09.
    SELECTION-SCREEN INCLUDE BLOCKS lms_sel.
  SELECTION-SCREEN END OF BLOCK ext_lms_sel.

SELECTION-SCREEN END OF SCREEN 2000.

*** End of Selection Screen definition


* F4-Help for queues
AT SELECTION-SCREEN ON VALUE-REQUEST FOR queue.
  PERFORM queue_f4_help.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR zifrnam.
  PERFORM zifrnam_f4_help.

*&---------------------------------------------------------------------*
*&      Form  zifrnam_f4_help
*&---------------------------------------------------------------------*
FORM zifrnam_f4_help.

  " 获取搜索帮助数据
  SELECT FROM sproxdat
    FIELDS DISTINCT
     ifr_name
    ,ifr_text
    WHERE obj_name1 LIKE 'Z%'
      AND object1 EQ 'CLAS'
    INTO TABLE @DATA(lt_sproxdat).
  SORT lt_sproxdat BY ifr_name.

  " 调用搜索帮助
  CALL FUNCTION 'F4IF_INT_TABLE_VALUE_REQUEST'
    EXPORTING
      retfield    = 'IFR_NAME'
      dynpprog    = sy-repid
      dynpnr      = sy-dynnr
      dynprofield = 'ZIFRNAM'
      value_org   = 'S'
    TABLES
      value_tab   = lt_sproxdat.
  IF sy-subrc NE 0.
    MESSAGE ID sy-msgid TYPE sy-msgty NUMBER sy-msgno
    WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*&      Form  queue_f4_help
*&---------------------------------------------------------------------*
FORM queue_f4_help.

  CONSTANTS lc_cache_size             TYPE int4 VALUE 200000.
  CONSTANTS lc_interfaces_display_max TYPE int4 VALUE   2000.


  STATICS sv_initialization_done TYPE sxmsflag.
  STATICS st_last_msgguid        TYPE sxmsmguid_rt.
  STATICS sv_last_exetimest_from TYPE timestampl.
  STATICS sv_last_exetimest_to   TYPE timestampl.
  STATICS sv_read_from_cache     TYPE sxmsflag.
  STATICS st_cache_queues        TYPE queue_t.

  DATA lv_queue_count    TYPE i.
  DATA lv_index          TYPE i.
  DATA lv_exetimest_from TYPE timestampl.                   "#EC NEEDED
  DATA lv_exetimest_to   TYPE timestampl.                   "#EC NEEDED
  DATA lv_title          TYPE char120.
  DATA lv_queue          TYPE trfcqnam. " input taken from field queueint as is
  DATA lv_queue_db       TYPE trfcqnam. " input after replacement of +/* with _/%
  DATA lv_cache_limit_exeeded   TYPE sxmsflag.
  DATA lv_display_limit_exeeded TYPE sxmsflag.
  DATA lt_f4_queues      TYPE queue_t.
  DATA lt_return_queue   TYPE STANDARD TABLE OF ddshretval.
  DATA lt_msgguid        TYPE sxmsmguid_rt.

  FIELD-SYMBOLS <queue>        TYPE queue_s.
  FIELD-SYMBOLS <return_queue> TYPE ddshretval.

  " get values from dynpro and do preparations
  PERFORM queue_f4_help_prepare CHANGING lt_msgguid[]
                                         lv_queue
                                         lv_queue_db
                                         lv_exetimest_from
                                         lv_exetimest_to
                                         lv_title.

  " check whether or not the cache needs to be initialized
  IF ( sv_initialization_done <> cl_xms_main=>co_true ) OR
     ( st_last_msgguid        <> lt_msgguid[]         ) OR
     ( sv_last_exetimest_from <> lv_exetimest_from    ) OR
     ( sv_last_exetimest_to   <> lv_exetimest_to      ).

    PERFORM queue_f4_help_read_queues_db USING    lc_cache_size
                                                  lt_msgguid[]
                                                  lv_exetimest_from
                                                  lv_exetimest_to
                                                  '' " fill cache for all queues
                                         CHANGING st_cache_queues[]
                                                  lv_cache_limit_exeeded.

    " we hold either all queue names in cache or none
    IF ( lv_cache_limit_exeeded = cl_xms_main=>co_false ).
      sv_read_from_cache = cl_xms_main=>co_true.
    ELSE.
      " in case not all queue names fit into the cache
      " we will not use the cache but read from database later on
      sv_read_from_cache = cl_xms_main=>co_false.
      FREE st_cache_queues[].
    ENDIF.

    sv_initialization_done = cl_xms_main=>co_true.
    st_last_msgguid[]      = lt_msgguid[].
    sv_last_exetimest_from = lv_exetimest_from.
    sv_last_exetimest_to   = lv_exetimest_to.

  ENDIF.

  " now get the queue names
  IF ( sv_read_from_cache = cl_xms_main=>co_true ).

    IF ( lv_queue IS INITIAL ).
      lv_queue = '*'.
    ENDIF.

    LOOP AT st_cache_queues[] ASSIGNING <queue>.
      IF ( <queue>-queueint CP lv_queue ).
        APPEND <queue> TO lt_f4_queues[].
      ENDIF.
    ENDLOOP.
    UNASSIGN <queue>.

    " reduce the set of all matching queue
    " according to maximum number of queue names to be displayed
    lv_queue_count = lines( lt_f4_queues[] ).
    IF ( lv_queue_count > lc_interfaces_display_max ).
      lv_index = lc_interfaces_display_max + 1.
      DELETE lt_f4_queues[] FROM lv_index.
      lv_display_limit_exeeded = cl_xms_main=>co_true.
    ENDIF.

  ELSE.

    " as we were not able to fill all queue names into the cache
    " we now need to access the database tables to read matching names
    PERFORM queue_f4_help_read_queues_db USING    lc_interfaces_display_max
                                                  lt_msgguid[]
                                                  lv_exetimest_from
                                                  lv_exetimest_to
                                                  lv_queue_db
                                         CHANGING lt_f4_queues[]
                                                  lv_display_limit_exeeded.
  ENDIF.

  lv_queue_count = lines( lt_f4_queues[] ).
  IF ( lv_queue_count > 1 ).

    IF ( lv_display_limit_exeeded = cl_xms_main=>co_true ).
      MESSAGE s016(es) WITH lc_interfaces_display_max.
    ENDIF.

    " F4-help
    CALL FUNCTION 'F4IF_INT_TABLE_VALUE_REQUEST'
      EXPORTING
        retfield        = 'TRFCQNAM'
        window_title    = lv_title
        value_org       = 'S'
      TABLES
        value_tab       = lt_f4_queues[]
        return_tab      = lt_return_queue[]
      EXCEPTIONS
        parameter_error = 1
        no_values_found = 2
        OTHERS          = 3.

    IF ( sy-subrc <> 0 ).
      MESSAGE ID sy-msgid TYPE sy-msgty NUMBER sy-msgno
                 WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
    ELSE.
      READ TABLE lt_return_queue[] INDEX 1
            ASSIGNING <return_queue>.
      IF ( sy-subrc EQ 0 ).
        queue = <return_queue>-fieldval.
        MESSAGE s307(5a) WITH <return_queue>-fieldval space.  "    & & übernommen
        UNASSIGN <return_queue>.
      ENDIF.
    ENDIF.
  ELSEIF ( lv_queue_count = 1 ).
    " if only one value was found -> no dialog
    READ TABLE lt_f4_queues[] INDEX 1
          ASSIGNING <queue>.
    IF ( sy-subrc = 0  ).
      queue = <queue>.
      UNASSIGN <queue>.
      MESSAGE s307(5a) WITH queue space. " & & übernommen
    ENDIF.

  ELSEIF ( lv_queue_count = 0 ).
    MESSAGE s800(5w). " Keinen Eintrag gefunden
  ENDIF.

  " free memory
  FREE lt_msgguid[].
  FREE lt_f4_queues[].
  FREE lt_return_queue[].

ENDFORM.                    " queue_f4_help

*&---------------------------------------------------------------------*
*&      Form  queue_f4_help_prepare
*&---------------------------------------------------------------------*
FORM queue_f4_help_prepare CHANGING ct_msgguid        TYPE sxmsmguid_rt
                                    cv_queue          TYPE trfcqnam
                                    cv_queue_db       TYPE trfcqnam
                                    cv_exetimest_from TYPE timestampl
                                    cv_exetimest_to   TYPE timestampl
                                    cv_title          TYPE char120.

  DATA lv_queue          TYPE trfcqnam.
  DATA lv_queue_db       TYPE trfcqnam.
  DATA lv_exetimest_from TYPE timestampl.
  DATA lv_exetimest_to   TYPE timestampl.
  DATA lv_title          TYPE char120.
  DATA lt_msgguid        TYPE sxmsmguid_rt.

  " read message IDs from dynpro
  PERFORM queue_f4_help_get_msgguid_tab CHANGING lt_msgguid[].

  " read queue from dynpro
  PERFORM queue_f4_help_get_queue       CHANGING lv_queue
                                                 lv_queue_db.

  " determine timestamps and title
  PERFORM queue_f4_help_title_and_times USING    lt_msgguid[]
                                        CHANGING lv_exetimest_from
                                                 lv_exetimest_to
                                                 lv_title.

  " assign result
  ct_msgguid[]      = lt_msgguid[].
  cv_queue          = lv_queue.
  cv_queue_db       = lv_queue_db.
  cv_exetimest_from = lv_exetimest_from.
  cv_exetimest_to   = lv_exetimest_to.
  cv_title          = lv_title.

  " free memory
  FREE lt_msgguid[].

ENDFORM.                    " queue_f4_help_prepare

*&---------------------------------------------------------------------*
*&      Form  queue_f4_help_get_msgguid_tab
*&---------------------------------------------------------------------*
FORM queue_f4_help_get_msgguid_tab CHANGING ct_msgguid TYPE sxmsmguid_rt.

  DATA lv_progname      TYPE sy-repid.
  DATA lv_dynnum        TYPE sy-dynnr.
  DATA ls_dynpro_field  TYPE dynpread.
  DATA ls_msgguid36     TYPE gt_msgguid_sel.
  DATA ls_msgguid32     TYPE sxmsmguid_rs.
  DATA lr_msgguid32     TYPE REF TO sxmsmguid_rs.
  DATA lt_msgguid32     TYPE sxmsmguid_rt.
  DATA lt_dynpro_fields TYPE TABLE OF dynpread.

  DEFINE convert_c36_to_c32.
    REPLACE ALL OCCURRENCES OF '-'
            IN &1
            WITH ''.
    CONDENSE &1 NO-GAPS.
    IF ( &1 CO '0123456789abcdefABCDEF ' ).
      &2 = &1.
    ELSE.
      CLEAR &2.
    ENDIF.
  END-OF-DEFINITION.

  " copy over content of msgguid[] and remove '-'
  ls_msgguid32-option = 'EQ'.
  ls_msgguid32-sign   = 'I'.
  LOOP AT msgguid[] INTO ls_msgguid36.
    convert_c36_to_c32 ls_msgguid36-low ls_msgguid32-low.
    IF ( ls_msgguid32-low IS NOT INITIAL ).
      APPEND ls_msgguid32 TO lt_msgguid32[].
    ENDIF.
  ENDLOOP.
  CLEAR ls_msgguid36.
  CLEAR ls_msgguid32.

  " now check for any change on the UI that is not yet reflected
  " by msgguid[] due to pending PAI ...

  " ... fill dynpro fields
  ls_dynpro_field-fieldname = 'MSGGUID-LOW'.
  APPEND ls_dynpro_field TO lt_dynpro_fields[].

  " ... get new msgguid
  lv_progname         = sy-repid.
  lv_dynnum           = sy-dynnr.
  CALL FUNCTION 'DYNP_VALUES_READ'
    EXPORTING
      dyname               = lv_progname
      dynumb               = lv_dynnum
    TABLES
      dynpfields           = lt_dynpro_fields[]
    EXCEPTIONS
      invalid_abapworkarea = 1
      invalid_dynprofield  = 2
      invalid_dynproname   = 3
      invalid_dynpronummer = 4
      invalid_request      = 5
      no_fielddescription  = 6
      invalid_parameter    = 7
      undefind_error       = 8
      double_conversion    = 9
      stepl_not_found      = 10.
  IF ( sy-subrc NE 0 ).
    CLEAR lt_dynpro_fields[].
  ENDIF.

  " ... and finally insert new msgguid input
  READ TABLE lt_dynpro_fields[] WITH KEY fieldname = 'MSGGUID-LOW'
        INTO ls_dynpro_field.
  IF ( sy-subrc = 0 ).
    ls_msgguid32-option = 'EQ'.
    ls_msgguid32-sign   = 'I'.
    convert_c36_to_c32 ls_dynpro_field-fieldvalue ls_msgguid32-low.

    IF ( lt_msgguid32[] IS INITIAL ).
      IF ( ls_msgguid32-low IS NOT INITIAL ).
        APPEND ls_msgguid32 TO lt_msgguid32[].
      ENDIF.
    ELSE.
      IF ( ls_msgguid32-low IS INITIAL ).
        DELETE lt_msgguid32[] TO 1.
      ELSE.
        READ TABLE lt_msgguid32[] INDEX 1
                   REFERENCE INTO lr_msgguid32.
        IF ( sy-subrc = 0 ).
          lr_msgguid32->low = ls_msgguid32-low.
        ENDIF.
        CLEAR lr_msgguid32.
      ENDIF.
    ENDIF.

  ENDIF.

  " reduce
  SORT lt_msgguid32[].
  DELETE ADJACENT DUPLICATES FROM lt_msgguid32[].

  " assign result
  ct_msgguid[] = lt_msgguid32[].

  " free memory
  FREE lt_msgguid32[].
  FREE lt_dynpro_fields[].

ENDFORM.                    " queue_f4_help_get_msgguid_tab

*&---------------------------------------------------------------------*
*&      Form  queue_f4_help_get_queue
*&---------------------------------------------------------------------*
FORM queue_f4_help_get_queue CHANGING cv_queue    TYPE trfcqnam
                                      cv_queue_db TYPE trfcqnam.

  DATA lv_queue         TYPE trfcqnam.
  DATA lv_queue_db      TYPE trfcqnam.
  DATA lv_progname      TYPE sy-repid.
  DATA lv_dynnum        TYPE sy-dynnr.
  DATA ls_dynpro_field  TYPE dynpread.
  DATA lt_dynpro_fields TYPE TABLE OF dynpread.

  " check for any change on the UI that is not yet reflected
  " by queue due to pending PAI ...

  " ... fill dynpro fields
  ls_dynpro_field-fieldname = 'QUEUE'.
  APPEND ls_dynpro_field TO lt_dynpro_fields[].

  " ... get queue
  lv_progname         = sy-repid.
  lv_dynnum           = sy-dynnr.
  CALL FUNCTION 'DYNP_VALUES_READ'
    EXPORTING
      dyname               = lv_progname
      dynumb               = lv_dynnum
    TABLES
      dynpfields           = lt_dynpro_fields[]
    EXCEPTIONS
      invalid_abapworkarea = 1
      invalid_dynprofield  = 2
      invalid_dynproname   = 3
      invalid_dynpronummer = 4
      invalid_request      = 5
      no_fielddescription  = 6
      invalid_parameter    = 7
      undefind_error       = 8
      double_conversion    = 9
      stepl_not_found      = 10.
  IF ( sy-subrc NE 0 ).
    CLEAR lt_dynpro_fields[].
  ENDIF.

  READ TABLE lt_dynpro_fields[] WITH KEY fieldname = 'QUEUE'
        INTO ls_dynpro_field.

  IF ( sy-subrc = 0 ).
    IF ( ls_dynpro_field-fieldvalue IS NOT INITIAL ).

      lv_queue    = ls_dynpro_field-fieldvalue(24).
      TRANSLATE lv_queue TO UPPER CASE.
      lv_queue_db = lv_queue.
      REPLACE ALL OCCURRENCES OF '+' IN lv_queue_db WITH '_'.
      REPLACE ALL OCCURRENCES OF '*' IN lv_queue_db WITH '%'.

    ENDIF.
  ENDIF.

  " assign result
  cv_queue    = lv_queue.
  cv_queue_db = lv_queue_db.

  " free memory
  FREE lt_dynpro_fields[].

ENDFORM.                    " queue_f4_help_get_queue

*&---------------------------------------------------------------------*
*&      Form  queue_f4_help_title_and_times
*&---------------------------------------------------------------------*
FORM queue_f4_help_title_and_times USING    ut_msgguid        TYPE sxmsmguid_rt
                                   CHANGING cv_exetimest_from TYPE timestampl
                                            cv_exetimest_to   TYPE timestampl
                                            cv_title          TYPE char120.
  DATA lv_exetimest_from TYPE timestampl.
  DATA lv_exetimest_to   TYPE timestampl.
  DATA lv_title          TYPE char120.
  DATA lv_date_from      TYPE c LENGTH 10.
  DATA lv_time_from      TYPE c LENGTH  8.
  DATA lv_date_to        TYPE c LENGTH 10.
  DATA lv_time_to        TYPE c LENGTH  8.


  IF ( ut_msgguid[] IS NOT INITIAL ).
    lv_title = 'Queue IDs for Selected Message IDs'(c12).
  ELSE.
    " use timestamp for queue selection
    " conversion of execution date to timestamp
    CONVERT DATE exedate
            TIME exetime
       INTO TIME STAMP lv_exetimest_from
            TIME ZONE sy-zonlo.
    WRITE exedate TO lv_date_from.
    WRITE exetime TO lv_time_from.
    CONCATENATE 'Selection According to Date Sent or Execution'(c04)
                lv_date_from
                lv_time_from
           INTO lv_title SEPARATED BY space.
    IF ( exe2date IS NOT INITIAL ).
      CONVERT DATE exe2date
              TIME exe2time
         INTO TIME STAMP lv_exetimest_to
              TIME ZONE sy-zonlo.
      WRITE exe2date TO lv_date_to.
      WRITE exe2time TO lv_time_to.
      CONCATENATE lv_title
                  'To'(c11)
                  lv_date_to
                  lv_time_to
             INTO lv_title
                  SEPARATED BY space.
    ENDIF.
  ENDIF.

  " assign result
  cv_exetimest_from = lv_exetimest_from.
  cv_exetimest_to   = lv_exetimest_to.
  cv_title          = lv_title.

ENDFORM.                    " queue_f4_help_title_and_times

*&---------------------------------------------------------------------*
*&      Form  queue_f4_help_where_clause
*&---------------------------------------------------------------------*
FORM queue_f4_help_where_clause USING    ut_msgguid      TYPE sxmsmguid_rt
                                         uv_queue_db     TYPE trfcqnam
                                         uv_exetimest_to TYPE timestampl
                                CHANGING cv_where_clause TYPE string.

  DATA lv_where_clause TYPE string.

  IF ( ut_msgguid[] IS NOT INITIAL ).
    lv_where_clause = 'msgguid in lt_msgguid[]'.            "#EC NOTEXT
  ELSE.

    lv_where_clause = 'exetimest >= lv_exetimest_from'.     "#EC NOTEXT
    IF ( uv_exetimest_to IS NOT INITIAL ).
      CONCATENATE lv_where_clause
                  'and exetimest <= lv_exetimest_to'        "#EC NOTEXT
             INTO lv_where_clause
                  SEPARATED BY space.

    ENDIF.
  ENDIF.
  IF ( uv_queue_db IS INITIAL ).
    CONCATENATE lv_where_clause
                'and queueint NE lv_queue'                  "#EC NOTEXT
           INTO lv_where_clause
                SEPARATED BY space.
  ELSE.
    CONCATENATE lv_where_clause
                'and queueint like lv_queue'                "#EC NOTEXT
           INTO lv_where_clause
                SEPARATED BY space.
  ENDIF.

  " assign result
  cv_where_clause = lv_where_clause.

ENDFORM.                    " queue_f4_help_where_clause

*&---------------------------------------------------------------------*
*&      Form  queue_f4_help_where_clause
*&---------------------------------------------------------------------*
FORM queue_f4_help_read_queues_db USING    uv_max_rows       TYPE int4
                                           ut_msgguid        TYPE sxmsmguid_rt
                                           uv_exetimest_from TYPE timestampl
                                           uv_exetimest_to   TYPE timestampl
                                           uv_queue_db       TYPE trfcqnam
                                  CHANGING ct_queues         TYPE queue_t
                                           cv_limit_exeeded  TYPE sxmsflag.
  DATA lv_rows           TYPE int4.
  DATA lv_lines          TYPE int4.
  DATA lv_max_rows       TYPE int4.
  DATA lv_where_clause   TYPE string.
  DATA lv_exetimest_from TYPE timestampl.                   "#EC NEEDED
  DATA lv_exetimest_to   TYPE timestampl.
  DATA lv_queue          TYPE trfcqnam.
  DATA lv_limit_exeeded  TYPE sxmsflag.
  DATA lv_master         TYPE tabname.
  DATA lv_master_retry   TYPE tabname.
  DATA lv_read_retry     TYPE sxmsflag.
  DATA lt_queues         TYPE queue_t.
  DATA lt_msgguid        TYPE sxmsmguid_rt.

  " copy input to local variable
  lv_max_rows       = uv_max_rows.
  lt_msgguid[]      = ut_msgguid[]. " just assignment, no copy
  lv_exetimest_from = uv_exetimest_from.
  lv_exetimest_to   = uv_exetimest_to.
  lv_queue          = uv_queue_db.

  " determine WHERE clause for this db access
  " keep in mind that the WHERE clause might differ:
  "  - for initialization of the cache the queue name is not considered
  "  - for retrieval of queue names for given queue the queue name
  "    obviously is taken into account
  PERFORM queue_f4_help_where_clause USING    lt_msgguid[]
                                              lv_queue
                                              lv_exetimest_to
                                     CHANGING lv_where_clause.

  " determine tables for selection (SXMSPMAST, SXMSPMAST2)
  CALL METHOD cl_xms_persist=>determine_table_container.
  CALL METHOD cl_xms_persist=>get_current_table_container
    IMPORTING
      ex_master       = lv_master
      ex_master_retry = lv_master_retry
      ex_read_retry   = lv_read_retry.

  " increase the maximum by 1 to unambiguously detect
  " that the maximum given by <uv_max_rows> has been exeeded
  lv_rows = lv_max_rows + 1.

  " read queues from primary master
  SELECT DISTINCT queueint
    FROM (lv_master)
         INTO TABLE lt_queues[]
         UP TO lv_rows ROWS
   WHERE (lv_where_clause) AND
         reorg = 'INI'.

  lv_lines = lines( lt_queues[] ).

  " if table switch is currently active
  " and the maximum number of rows is not yet exceeded ...
  IF ( lv_read_retry = if_xms_main=>co_true ) AND
     ( lv_lines      <= lv_max_rows         ).

    " ... read queues from secondary master
    SELECT DISTINCT queueint
      FROM (lv_master_retry)
           APPENDING TABLE lt_queues[]
           UP TO lv_rows ROWS
     WHERE (lv_where_clause)  AND
           reorg = 'INI'.
  ENDIF.

  SORT lt_queues[] AS TEXT.
  DELETE ADJACENT DUPLICATES FROM lt_queues[].

  lv_lines = lines( lt_queues[] ).

  IF ( lv_lines <= lv_max_rows ).
    lv_limit_exeeded = cl_xms_main=>co_false.
  ELSE.
    lv_lines = lv_max_rows + 1.
    DELETE lt_queues[] FROM lv_lines.
    lv_limit_exeeded = cl_xms_main=>co_true.
  ENDIF.

  " assign result
  ct_queues[] = lt_queues[].
  cv_limit_exeeded = lv_limit_exeeded.

  " free memory
  FREE lt_queues[].

ENDFORM.                    " queue_f4_help_where_clause
