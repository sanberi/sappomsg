*----------------------------------------------------------------------*
* INCLUDE RSXMB_SEL_MSG_APPL
*----------------------------------------------------------------------*

************************************************************************
*   definition of class lcl_application
************************************************************************

CLASS lcl_application DEFINITION.

  PUBLIC SECTION.
    DATA: docking_container  TYPE REF TO cl_gui_docking_container.

    METHODS:
      constructor
        IMPORTING view TYPE c OPTIONAL,
      refresh,
      build_list,
      build_display_list,
      create_list
        IMPORTING no_grid_refresh TYPE c OPTIONAL,
      display_childs,
      display_list
        IMPORTING filtered_entries TYPE lvc_t_fidx OPTIONAL
                  no_grid_refresh  TYPE c OPTIONAL,
      display_status,
      display_status_single
        CHANGING msgtab TYPE zsxmsmsgdsp,
      display_text,
      get_selected_row,
      compare_versions,
      get_error,
      get_all_rows,
      no_vers,
      get_version,
      display_version,
      restart,
      accept,
      terminate,
      history,
      check_list,
      check_list2 IMPORTING all_entries TYPE sxmsflag,
      get_scroll_info,
      set_scroll_info,
      show_legend,
* view implementation for BPM
      get_perspective
        EXPORTING view TYPE c,
      set_focus,
      get_lms_sel_crit
        IMPORTING only_full_qualified_names TYPE sxmsflag DEFAULT space
        RETURNING VALUE(rt_sel_crit)        TYPE sxmsdata_tupel_tab,
      show_lms_extr,
      get_event_info,
      exclude_toolbar_func.

    METHODS: display_error    IMPORTING msgguid TYPE sxmsmguid
                                        pid     TYPE sxmspid
                                          OPTIONAL
                                        client  TYPE symandt
                                        version TYPE sxmslsqnbr,
      show_adapter_moni IMPORTING direction TYPE c,
      show_queue_moni,
      show_sequence_moni.

*    methods: get_idoc_messages exporting msgguids type sxmsmguidt.

  PRIVATE SECTION.
    DATA: "contmsglist        TYPE REF TO cl_gui_custom_container,
      g_splitter         TYPE REF TO cl_gui_splitter_container
    , g_container_1      TYPE REF TO cl_gui_container
    , g_container_2      TYPE REF TO cl_gui_container
    , g_html_viewer      TYPE REF TO cl_gui_html_viewer
    , msglist            TYPE REF TO cl_gui_alv_grid
    , xmlsource          TYPE REF TO if_xms_xmlsource
    , factory            TYPE REF TO if_xms_factory
    , message_factory    TYPE REF TO if_xms_message_factory
    , message_registry   TYPE REF TO if_xms_message_registry
    , error              TYPE REF TO cl_xms_msghdr30_error
    , manifest           TYPE REF TO cl_xms_msghdr30_manifest
    , mt                 TYPE sxms_mf_t
    , ms                 TYPE sxms_mf_s
    , gt_fieldcat        TYPE lvc_t_fcat
    , gs_fieldcat        TYPE lvc_s_fcat
    , gs_layout          TYPE lvc_s_layo
    , g_grid_view TYPE c.

    METHODS:
      invoke_comp_vers IMPORTING line_no  TYPE lvc_s_roid-row_id,
      invoke_adapter_moni IMPORTING direction TYPE c
                                    line_no   TYPE lvc_s_roid-row_id,
      invoke_queue_moni IMPORTING line_no  TYPE lvc_s_roid-row_id,
      invoke_sequence_moni IMPORTING line_no  TYPE lvc_s_roid-row_id,
      invoke_mmf_moni IMPORTING line_no  TYPE lvc_s_roid-row_id,
      invoke_sproxy
        IMPORTING
          itf_name TYPE prx_ifrnam
          itf_ns   TYPE prx_nspce,
      on_hotspot_click
        FOR EVENT hotspot_click OF cl_gui_alv_grid
        IMPORTING e_row_id e_column_id es_row_no,
      on_double_click
        FOR EVENT double_click OF cl_gui_alv_grid
        IMPORTING e_row e_column es_row_no,
      on_after_user_command
        FOR EVENT after_user_command OF cl_gui_alv_grid
        IMPORTING e_ucomm e_saved e_not_processed,
      get_bpm_fields
        IMPORTING msgline LIKE LINE OF gt_msgtab_ext
        EXPORTING msgtab  LIKE gt_msgtab_ext,
      admin_check IMPORTING p_action  TYPE c
                            p_master  TYPE zsxmsmsgdsp
                  EXPORTING p_allowed TYPE c,
      display_payload_check IMPORTING p_activity TYPE activ_auth
                                      p_master   TYPE zsxmsmsgdsp
                            EXPORTING p_allowed  TYPE  sxmsflag.

ENDCLASS.                    "LCL_APPLICATION DEFINITION

************************************************************************
*   implementation of class lcl_application
************************************************************************

CLASS lcl_application IMPLEMENTATION.

* method constructor
  METHOD constructor.
* remember the view in which the grid was started (BPM)
    CLEAR g_grid_view.
    g_grid_view = view.
* get the persisted messages
    REFRESH: gt_msgtab_ext.
    main = cl_xms_main=>create_xmb( ).
    CALL METHOD build_list.
* any message found?
    READ TABLE gt_msgtab_ext INDEX 1
      TRANSPORTING NO FIELDS.
    IF sy-subrc = 0.
      CALL METHOD create_list
        EXPORTING
          no_grid_refresh = 'X'.
      CALL METHOD display_list.
    ENDIF.

  ENDMETHOD.                    "LCL_APPLICATION

* method create_list
  METHOD create_list.
    DATA: alv_variant TYPE disvariant,
          alv_save    TYPE c.
    DATA lt_lms_sel_crit     TYPE sxmsdata_tupel_tab.
    DATA ls_lms_sel_crit     LIKE LINE OF lt_lms_sel_crit.
    DATA lv_tabix_1          TYPE num1.
    DATA lv_comp_name_ext    TYPE string.
    DATA lv_whole_text       TYPE string.
    FIELD-SYMBOLS <fieldcat> LIKE LINE OF gt_fieldcat.


*   IMPORTING no_grid_refresh TYPE c OPTIONAL,
* sort grid output (BPM)
    DATA: lt_sort TYPE lvc_t_sort,
          ls_sort TYPE lvc_s_sort.
* create main container
    CREATE OBJECT g_custom_container
      EXPORTING
        container_name              = 'MSGLIST'
      EXCEPTIONS
        cntl_error                  = 1
        cntl_system_error           = 2
        create_error                = 3
        lifetime_error              = 4
        lifetime_dynpro_dynpro_link = 5.
    IF sy-subrc <> 0.
      MESSAGE a000(tree_control_msg).
    ENDIF.

* create control
* divide the container into 2 parts
    CREATE OBJECT g_splitter
      EXPORTING
        parent  = g_custom_container
        rows    = 2
        columns = 1
      EXCEPTIONS
        OTHERS  = 1.
    IF sy-subrc <> 0.
      MESSAGE a000(tree_control_msg).
    ENDIF.

    CALL METHOD g_splitter->set_row_height
      EXPORTING
        id     = 1
        height = 10.

* assign control to container
* left side is reserved for the tree control
    CALL METHOD g_splitter->get_container
      EXPORTING
        row       = 1
        column    = 1
      RECEIVING
        container = g_container_1.

* rigth side is reserved for the html controls
    CALL METHOD g_splitter->get_container
      EXPORTING
        row       = 2
        column    = 1
      RECEIVING
        container = g_container_2.

    CREATE OBJECT g_html_viewer
      EXPORTING
        parent             = g_container_1
      EXCEPTIONS
        cntl_error         = 1
        cntl_install_error = 2
        dp_install_error   = 3
        dp_error           = 4.
    IF sy-subrc <> 0.
      MESSAGE a000(tree_control_msg).
    ENDIF.

    CREATE OBJECT msglist
      EXPORTING
        i_parent = g_container_2.

    SET HANDLER on_hotspot_click FOR msglist.
    SET HANDLER on_double_click FOR msglist.
    SET HANDLER on_after_user_command FOR msglist.

* Build the fieldcat
    CALL FUNCTION 'LVC_FIELDCATALOG_MERGE'
      EXPORTING
        i_structure_name   = 'ZSXMSMSGDSP'
        i_bypassing_buffer = 'X'
      CHANGING
        ct_fieldcat        = gt_fieldcat.

* modify the standard layout
    CLEAR: gs_layout.
    IF g_grid_view = c_process_view.
      gs_layout-grid_title = TEXT-t04.
    ELSE.
      gs_layout-grid_title = TEXT-t01.
    ENDIF.
*    gs_layout-info_fname = 'LINECOLOR'.
    gs_layout-zebra = 'X'.
    gs_layout-cwidth_opt = 'X'.
    gs_layout-sel_mode = 'D'.
    gs_layout-countfname = 'COUNT'.
* modify the fieldcatalog
    LOOP AT gt_fieldcat INTO gs_fieldcat.

      CASE gs_fieldcat-fieldname.
        WHEN 'MSGGUID'.                          " message guid
          gs_fieldcat-no_out     = 'X'.
          gs_fieldcat-tech     = 'X'.
        WHEN 'PID'.                              " pipeline id
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 28.
          ELSE.
            gs_fieldcat-col_pos    = 21.
          ENDIF.
          gs_fieldcat-coltext    = TEXT-c07.
          gs_fieldcat-seltext    = TEXT-018.
          gs_fieldcat-col_opt    = 'X'.
        WHEN 'MSGTYPE'.                          " message type
          gs_fieldcat-no_out     = 'X'.
          gs_fieldcat-tech     = 'X'.
        WHEN 'MSGSTATE'.                         " message state
          gs_fieldcat-no_out     = 'X'.
        WHEN 'QOSMODE'.                          " quality of service
          gs_fieldcat-no_out     = 'X'.
        WHEN 'EXETIMEST'.                        " execution time stamp
          gs_fieldcat-coltext    = TEXT-099.
          gs_fieldcat-seltext    = TEXT-099.
          gs_fieldcat-tech       = 'X'.
          gs_fieldcat-no_out     = 'X'.
        WHEN 'INITTIMEST'.                       " initial time stamp
          gs_fieldcat-coltext    = TEXT-100.
          gs_fieldcat-seltext    = TEXT-100.
          gs_fieldcat-tech       = 'X'.
          gs_fieldcat-no_out     = 'X'.
        WHEN 'SENDTIMEST'.                       " time stamp of sending
          gs_fieldcat-coltext    = TEXT-101.
          gs_fieldcat-seltext    = TEXT-101.
          gs_fieldcat-tech       = 'X'.
          gs_fieldcat-no_out     = 'X'.
        WHEN 'SNDRGUID'.                         " sender id
          gs_fieldcat-no_out     = 'X'.
          gs_fieldcat-tech       = 'X'.

        WHEN 'QUEUEGUID'.                        " queue id
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 33.
          ELSE.
            gs_fieldcat-col_pos    = 25.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-149.
          gs_fieldcat-coltext    = TEXT-148.
          gs_fieldcat-hotspot    = 'X'.
        WHEN 'EO_REFID'.                         " reference id
          gs_fieldcat-coltext    = TEXT-095.
          gs_fieldcat-seltext    = TEXT-095.
          gs_fieldcat-no_out     = 'X'.
        WHEN 'EO_REFVAL'.                        " reference value
          gs_fieldcat-coltext    = TEXT-096.
          gs_fieldcat-seltext    = TEXT-096.
          gs_fieldcat-no_out     = 'X'.
        WHEN 'ADAPT_TYP'.                        " adapter (outbound)
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 8.
          ELSE.
            gs_fieldcat-col_pos    = 22.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-043.
          gs_fieldcat-coltext    = TEXT-047.
          gs_fieldcat-col_opt    = 'X'.
          gs_fieldcat-hotspot    = 'X'.
        WHEN 'ADAPT_STAT'.                       " adapter state
          gs_fieldcat-no_out     = 'X'.
          gs_fieldcat-tech       = 'X'.
        WHEN 'PARENTMSG'.                        " has parent
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 38.
          ELSE.
            gs_fieldcat-col_pos    = 30.
          ENDIF.
          gs_fieldcat-coltext    = TEXT-024.
          gs_fieldcat-seltext    = TEXT-014.
          gs_fieldcat-just       = 'L'.
          gs_fieldcat-col_opt    = 'X'.
          gs_fieldcat-hotspot    = 'X'.
          gs_fieldcat-no_zero    = 'X'.
        WHEN 'CHILDCOUNT'.                       " has children
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 32.
          ELSE.
            gs_fieldcat-col_pos    = 24.
          ENDIF.
          gs_fieldcat-coltext    = TEXT-032.
          gs_fieldcat-seltext    = TEXT-031.
          gs_fieldcat-col_opt    = 'X'.
          gs_fieldcat-no_zero    = 'X'.
          gs_fieldcat-no_out     = 'X'.
        WHEN 'MANDT'.                           " SAP client former field CLIENT
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 34.
          ELSE.
            gs_fieldcat-col_pos    = 26.
          ENDIF.
          gs_fieldcat-tech       = space.
        WHEN 'ADMINUSER'.                        " administrator
          gs_fieldcat-no_out     = 'X'.
        WHEN 'GEN_ENTRY'.                        " gen flag
          gs_fieldcat-no_out     = 'X'.
          gs_fieldcat-tech       = 'X'.
        WHEN 'BULKMESSAGE'.                        " bulk message flag
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 46.
          ELSE.
            gs_fieldcat-col_pos    = 20.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-167.
          gs_fieldcat-coltext    = TEXT-166.
          gs_fieldcat-col_opt    = 'X'.
          gs_fieldcat-icon       = 'X'.
          gs_fieldcat-hotspot    = 'X'.
        WHEN 'MANUALSTAT'.                       " status manual set
          gs_fieldcat-coltext    = TEXT-102.
          gs_fieldcat-seltext    = TEXT-102.
          gs_fieldcat-no_out     = 'X'.
        WHEN 'RETRYCOUNT'.                       " retry counter
          gs_fieldcat-no_out     = 'X'.
          gs_fieldcat-tech       = 'X'.
        WHEN 'ITFACTION'.                        " delete/archive flag
          gs_fieldcat-no_out     = 'X'.
        WHEN 'COMMITACT'.                        " commit flag
          gs_fieldcat-no_out     = 'X'.
          gs_fieldcat-tech       = 'X'.
        WHEN 'EO_REFID_I'.                       " ref id (inbound)
          gs_fieldcat-coltext    = TEXT-093.
          gs_fieldcat-seltext    = TEXT-093.
          gs_fieldcat-col_opt    = 'X'.
          gs_fieldcat-no_out     = 'X'.
        WHEN 'EO_REFVL_I'.                       " ref value (inbound)
          gs_fieldcat-coltext    = TEXT-094.
          gs_fieldcat-seltext    = TEXT-094.
          gs_fieldcat-col_opt    = 'X'.
          gs_fieldcat-no_out     = 'X'.
        WHEN 'ADAPT_TP_I'.                       " adapter (inbound)
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 7.
          ELSE.
            gs_fieldcat-col_pos    = 21.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-055.
          gs_fieldcat-coltext    = TEXT-053.
          gs_fieldcat-col_opt    = 'X'.
          gs_fieldcat-hotspot    = 'X'.
        WHEN 'REST_VERS'.                        " restart version
          gs_fieldcat-coltext    = TEXT-103.
          gs_fieldcat-seltext    = TEXT-103.
          gs_fieldcat-no_out     = 'X'.
        WHEN 'EO_REFID_O'.                       " ref id (outbound)
          gs_fieldcat-coltext    = TEXT-091.
          gs_fieldcat-seltext    = TEXT-091.
          gs_fieldcat-col_opt    = 'X'.
          gs_fieldcat-no_out     = 'X'.
        WHEN 'EO_REFVL_O'.                       " ref value (outbound)
*         gs_fieldcat-col_pos
          gs_fieldcat-coltext    = TEXT-092.
          gs_fieldcat-seltext    = TEXT-092.
          gs_fieldcat-col_opt    = 'X'.
          gs_fieldcat-no_out     = 'X'.
        WHEN 'QUEUEINT'.                         " internal queue name
          gs_fieldcat-no_out     = 'X'.
          gs_fieldcat-tech       = 'X'.
        WHEN 'QUEUENAME'.                         " internal queue name
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 33.
          ELSE.
            gs_fieldcat-col_pos    = 25.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-056.
          gs_fieldcat-coltext    = TEXT-056.
          gs_fieldcat-hotspot    = 'X'.
        WHEN 'REF_TO_MSG'.                         " internal queue name
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 36.
          ELSE.
            gs_fieldcat-col_pos    = 28.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-087.
          gs_fieldcat-coltext    = TEXT-088.
          gs_fieldcat-just       = 'L'.
          gs_fieldcat-col_opt    = 'X'.
          gs_fieldcat-hotspot    = 'X'.
          gs_fieldcat-no_zero    = 'X'.
        WHEN 'REF_TO_REC_MSG'.                         " internal queue name
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 37.
          ELSE.
            gs_fieldcat-col_pos    = 29.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-089.
          gs_fieldcat-coltext    = TEXT-090.
          gs_fieldcat-just       = 'L'.
          gs_fieldcat-col_opt    = 'X'.
          gs_fieldcat-hotspot    = 'X'.
          gs_fieldcat-no_zero    = 'X'.
        WHEN 'ACK_STATE'.                       " acknowledgment state
          gs_fieldcat-no_out     = 'X'.
          gs_fieldcat-tech       = 'X'.
        WHEN 'REORG'.
          gs_fieldcat-no_out = 'X'.
          gs_fieldcat-tech   = 'X'.
        WHEN 'RND_NUMBER'.
          gs_fieldcat-no_out = 'X'.
          gs_fieldcat-tech   = 'X'.
        WHEN 'STATUS'.                       " job state
          gs_fieldcat-no_out     = 'X'.
          gs_fieldcat-tech       = 'X'.
        WHEN 'JOB_ID'.                        " job id
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 35.
          ELSE.
            gs_fieldcat-col_pos    = 27.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-117.
          gs_fieldcat-coltext    = TEXT-118.
          gs_fieldcat-col_opt    = 'X'.
        WHEN 'OB_PARTY'.                        " outbound system name
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 14.
          ELSE.
            gs_fieldcat-col_pos    = 7.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-119.
          gs_fieldcat-coltext    = TEXT-120.
        WHEN 'OB_PARTY_TYPE'.                        " outbound system name
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 15.
          ELSE.
            gs_fieldcat-col_pos    = 8.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-123.
          gs_fieldcat-coltext    = TEXT-124.
        WHEN 'OB_PARTY_AGENCY'.                        " outbound system name
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 16.
          ELSE.
            gs_fieldcat-col_pos    = 9.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-121.
          gs_fieldcat-coltext    = TEXT-122.
        WHEN 'OB_SYSTEM'.                        " outbound system name
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 17.
          ELSE.
            gs_fieldcat-col_pos    = 10.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-073.
          gs_fieldcat-coltext    = TEXT-074.
        WHEN 'OB_NS'.                            " outbound interface namespace
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 18.
          ELSE.
            gs_fieldcat-col_pos    = 11.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-075.
          gs_fieldcat-coltext    = TEXT-076.
        WHEN 'OB_NAME'.                          " outbound interface name
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 19.
          ELSE.
            gs_fieldcat-col_pos    = 12.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-077.
          gs_fieldcat-coltext    = TEXT-078.
          gs_fieldcat-hotspot    = 'X'.
        WHEN 'OB_OPERATION'.                          " outbound operation
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 20.
          ELSE.
            gs_fieldcat-col_pos    = 13.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-172.
          gs_fieldcat-coltext    = TEXT-171.
        WHEN 'IB_PARTY'.                        " outbound system name
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 21.
          ELSE.
            gs_fieldcat-col_pos    = 14.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-125.
          gs_fieldcat-coltext    = TEXT-126.
        WHEN 'IB_PARTY_TYPE'.                        " outbound system name
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 22.
          ELSE.
            gs_fieldcat-col_pos    = 15.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-129.
          gs_fieldcat-coltext    = TEXT-130.
        WHEN 'IB_PARTY_AGENCY'.                        " outbound system name
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 23.
          ELSE.
            gs_fieldcat-col_pos    = 16.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-127.
          gs_fieldcat-coltext    = TEXT-128.
        WHEN 'IB_SYSTEM'.                        " inbound system name
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 24.
          ELSE.
            gs_fieldcat-col_pos    = 17.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-079.
          gs_fieldcat-coltext    = TEXT-080.
        WHEN 'IB_NS'.                            " inbound interface namespace
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 25.
          ELSE.
            gs_fieldcat-col_pos    = 18.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-081.
          gs_fieldcat-coltext    = TEXT-082.
        WHEN 'IB_NAME'.                          " inbound interface name
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 26.
          ELSE.
            gs_fieldcat-col_pos    = 19.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-083.
          gs_fieldcat-coltext    = TEXT-084.
          gs_fieldcat-hotspot    = 'X'.
        WHEN 'IB_OPERATION'.                          " inbound operation
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 27.
          ELSE.
            gs_fieldcat-col_pos    = 20.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-174.
          gs_fieldcat-coltext    = TEXT-173.
        WHEN 'ERRCAT'.
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 45.
          ELSE.
            gs_fieldcat-col_pos    = 37.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-131.
          gs_fieldcat-coltext    = TEXT-131.
        WHEN 'ERRCODE'.
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 46.
          ELSE.
            gs_fieldcat-col_pos    = 38.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-133.
          gs_fieldcat-coltext    = TEXT-133.
        WHEN 'ERRLABEL'.
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 47.
          ELSE.
            "gs_fieldcat-col_pos    = 39.
            gs_fieldcat-col_pos    = 20.
            "gs_fieldcat-no_out = abap_false.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-186.
          gs_fieldcat-coltext    = TEXT-186.
        WHEN 'STATICON'.                         " message state as icon
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 10.
          ELSE.
            gs_fieldcat-no_out = abap_true.
            gs_fieldcat-fix_column = 'X'.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-004.
          gs_fieldcat-coltext    = TEXT-033.
          gs_fieldcat-icon       = 'X'.
          gs_fieldcat-hotspot    = 'X'.
        WHEN 'ADAPTSTATICON'.                   " Overall status as icon
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 11.
          ELSE.
            gs_fieldcat-col_pos    = 1.
            gs_fieldcat-no_out = abap_false.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-184.
          gs_fieldcat-coltext    = TEXT-185.
          gs_fieldcat-icon       = 'X'.
          gs_fieldcat-hotspot    = 'X'.
        WHEN 'ADAPICON'.                         " adapter state as icon
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 9.
*            gs_fieldcat-fix_column = 'X'.
          ELSE.
            gs_fieldcat-col_pos    = 23.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-044.
          gs_fieldcat-coltext    = TEXT-138.
          gs_fieldcat-scrtext_l = TEXT-140.
          gs_fieldcat-scrtext_m = TEXT-139.
          gs_fieldcat-scrtext_s = TEXT-138.
          gs_fieldcat-tooltip = TEXT-140.
          gs_fieldcat-icon       = 'X'.
          gs_fieldcat-hotspot    = 'X'.
        WHEN 'ACKSTATICON'.  " state of acknowledgement message as icon
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 11.
          ELSE.
            gs_fieldcat-col_pos    = 2.
            gs_fieldcat-fix_column = 'X'.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-006.
          gs_fieldcat-coltext    = TEXT-041.
          gs_fieldcat-icon       = 'X'.
        WHEN 'INITDATE'.                         " execution date
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 4.
          ELSE.
            gs_fieldcat-col_pos    = 3.
          ENDIF.
          gs_fieldcat-coltext    = TEXT-c04.
          gs_fieldcat-seltext    = TEXT-063.
          gs_fieldcat-fix_column = 'X'.
        WHEN 'INITTIME'.                         " exec time (start)
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 5.
          ELSE.
            gs_fieldcat-col_pos    = 4.
          ENDIF.
          gs_fieldcat-coltext    = TEXT-064.
          gs_fieldcat-fix_column = 'X'.
          gs_fieldcat-seltext    = TEXT-175.
        WHEN 'EXEDATE'.                         " execution date
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 12.
          ELSE.
            gs_fieldcat-col_pos    = 5.
            gs_fieldcat-fix_column = 'X'.
          ENDIF.
          gs_fieldcat-coltext    = TEXT-c10.
          gs_fieldcat-seltext    = TEXT-165.
        WHEN 'EXETIME'.                          " execution time (end)
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 13.
          ELSE.
            gs_fieldcat-col_pos    = 6.
            gs_fieldcat-fix_column = 'X'.
          ENDIF.
          gs_fieldcat-coltext    = TEXT-065.
          gs_fieldcat-seltext    = TEXT-176.
          gs_fieldcat-hotspot    = 'X'.
        WHEN 'SENDDATE'.                         " senddate
          gs_fieldcat-coltext    = TEXT-c02.
          gs_fieldcat-seltext    = TEXT-066.
          gs_fieldcat-no_out     = 'X'.
        WHEN 'SENDTIME'.                         " sendtime
          gs_fieldcat-seltext    = TEXT-067.
          gs_fieldcat-coltext    = TEXT-c03.
          gs_fieldcat-no_out     = 'X'.
        WHEN 'TYPETEXT'.                         " message type text
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 34.
          ELSE.
            gs_fieldcat-col_pos    = 26.
          ENDIF.
          gs_fieldcat-coltext    = TEXT-c06.
          gs_fieldcat-seltext    = TEXT-022.
        WHEN 'VERSION'.                          " message version
          gs_fieldcat-no_out     = 'X'.
        WHEN 'PELNAME'.                          " pipeline element
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 41.
          ELSE.
            gs_fieldcat-col_pos    = 33.
          ENDIF.
          gs_fieldcat-seltext    = TEXT-068.
          gs_fieldcat-coltext    = TEXT-008.
          gs_fieldcat-col_opt    = 'X'.
        WHEN 'LOG_ICON'.                         " log
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 24.
          ELSE.
            gs_fieldcat-col_pos    = 17.
          ENDIF.
          gs_fieldcat-coltext    = TEXT-c08.
          gs_fieldcat-seltext    = TEXT-023.
          gs_fieldcat-icon       = 'X'.
          gs_fieldcat-no_out     = 'X'.
        WHEN 'INT_TIMEST'.                       " internal time stamp
          gs_fieldcat-no_out     = 'X'.
          gs_fieldcat-tech       = 'X'.
        WHEN 'INT_NUM'.                          " internal counter
          gs_fieldcat-no_out     = 'X'.
          gs_fieldcat-tech       = 'X'.
        WHEN 'LINECOLOR'.                        " line color
          gs_fieldcat-no_out     = 'X'.
          gs_fieldcat-tech       = 'X'.
          gs_fieldcat-emphasize  = 'X'.
        WHEN 'EXPANDED'.                         " display + versions
          gs_fieldcat-no_out     = 'X'.
          gs_fieldcat-tech       = 'X'.
        WHEN 'QUEUEICON'.                        " queue state
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 42.
          ELSE.
            gs_fieldcat-col_pos    = 34.
          ENDIF.
          gs_fieldcat-coltext    = TEXT-057.
          gs_fieldcat-seltext    = TEXT-058.
          gs_fieldcat-icon       = 'X'.
        WHEN 'QUEUESTATE'.
          gs_fieldcat-tech   = 'X'.
          gs_fieldcat-no_out = 'X'.
        WHEN 'REORGICON'.
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 43.
          ELSE.
            gs_fieldcat-col_pos    = 35.
          ENDIF.
          gs_fieldcat-coltext    = TEXT-114.
          gs_fieldcat-seltext    = TEXT-112.
          gs_fieldcat-icon       = 'X'.
          gs_fieldcat-col_opt    = 'X'.
        WHEN 'JOBICON'.                        " job state
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 44.
          ELSE.
            gs_fieldcat-col_pos    = 36.
          ENDIF.
          gs_fieldcat-coltext    = TEXT-115.
          gs_fieldcat-seltext    = TEXT-116.
          gs_fieldcat-icon       = 'X'.
          gs_fieldcat-col_opt    = 'X'.
        WHEN 'VERS'.
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 47.
          ELSE.
            gs_fieldcat-col_pos    = 39.
          ENDIF.
        WHEN 'DIRPARTY'.
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 1.
            gs_fieldcat-fix_column = 'X'.
            gs_fieldcat-col_opt = 'X'.
            gs_fieldcat-scrtext_l = TEXT-143.
            gs_fieldcat-scrtext_m = TEXT-143.
            gs_fieldcat-scrtext_s = TEXT-145.
          ELSE.
            gs_fieldcat-no_out    = 'X'.
          ENDIF.
        WHEN 'DIRSERVICE'.
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 2.
            gs_fieldcat-fix_column = 'X'.
            gs_fieldcat-col_opt = 'X'.
            gs_fieldcat-scrtext_l = TEXT-144.
            gs_fieldcat-scrtext_m = TEXT-144.
            gs_fieldcat-scrtext_s = TEXT-146.
          ELSE.
            gs_fieldcat-no_out    = 'X'.
          ENDIF.
        WHEN 'WI_ID'.
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 3.
*            gs_fieldcat-key = 'X'.
            gs_fieldcat-fix_column = 'X'.
            gs_fieldcat-col_opt = 'X'.
            gs_fieldcat-hotspot    = 'X'.
            gs_fieldcat-reptext = TEXT-141.
            gs_fieldcat-scrtext_l = TEXT-142.
            gs_fieldcat-scrtext_m = TEXT-142.
            gs_fieldcat-scrtext_s = TEXT-141.
            gs_fieldcat-just = 'L'.
          ELSE.
            gs_fieldcat-no_out    = 'X'.
          ENDIF.
        WHEN 'TASK'.
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 6.
            gs_fieldcat-col_opt = 'X'.
            gs_fieldcat-hotspot    = 'X'.
          ELSE.
            gs_fieldcat-no_out    = 'X'.
          ENDIF.
        WHEN 'XI_PROXY'.
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 28.
            gs_fieldcat-col_opt = 'X'.
            gs_fieldcat-hotspot    = 'X'.
          ELSE.
            gs_fieldcat-no_out    = 'X'.
          ENDIF.
        WHEN 'MESSAGE_ID'.
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 31.
          ELSE.
            gs_fieldcat-col_pos    = 23.
          ENDIF.
          gs_fieldcat-coltext    = TEXT-170.
          gs_fieldcat-seltext    = TEXT-003.
          gs_fieldcat-just       = 'L'.
*          gs_fieldcat-edit       = 'X'.
          gs_fieldcat-hotspot    = 'X'.
        WHEN 'PERSIST_ID'.
          IF g_grid_view = c_process_view.
            gs_fieldcat-col_pos    = 48.
          ELSE.
            gs_fieldcat-col_pos    = 40.
          ENDIF.
          gs_fieldcat-coltext    = TEXT-169.
          gs_fieldcat-seltext    = TEXT-168.
          gs_fieldcat-just       = 'L'.
*          gs_fieldcat-edit       = 'X'.
          gs_fieldcat-hotspot    = 'X'.
        WHEN 'AT1'.
          gs_fieldcat-coltext    = TEXT-at1.
          gs_fieldcat-seltext    = TEXT-at1.
        WHEN 'AT2'.
          gs_fieldcat-coltext    = TEXT-at2.
          gs_fieldcat-seltext    = TEXT-at2.
        WHEN 'AT3'.
          gs_fieldcat-coltext    = TEXT-at3.
          gs_fieldcat-seltext    = TEXT-at3.
        WHEN 'AT4'.
          gs_fieldcat-coltext    = TEXT-at4.
          gs_fieldcat-seltext    = TEXT-at4.
        WHEN 'AT5'.
          gs_fieldcat-coltext    = TEXT-at5.
          gs_fieldcat-seltext    = TEXT-at5.
      ENDCASE.
      MODIFY gt_fieldcat FROM gs_fieldcat INDEX sy-tabix.
    ENDLOOP.

    lt_lms_sel_crit = get_lms_sel_crit( 'X' ). "Only non wildcard names
    lv_tabix_1 = 0.
    IF lines( lt_lms_sel_crit ) > 0.
      LOOP AT lt_lms_sel_crit INTO ls_lms_sel_crit.
        IF sy-tabix > 9.
          EXIT.
        ENDIF.
        lv_tabix_1 = sy-tabix.
        lv_comp_name_ext = |AT{ lv_tabix_1 }|.
        READ TABLE gt_fieldcat ASSIGNING <fieldcat> WITH KEY fieldname = lv_comp_name_ext.
        IF sy-subrc <> 0. "Simply skip if assignment failure
          lv_tabix_1 = 9.
          EXIT.
        ENDIF.
        <fieldcat>-seltext = <fieldcat>-coltext = lv_whole_text = |{ TEXT-atx } '{ ls_lms_sel_crit-name }'|.
        IF <fieldcat>-coltext <> lv_whole_text. " Make sure length is sufficient for complete attribute name
          <fieldcat>-seltext = <fieldcat>-coltext = ls_lms_sel_crit-name.
        ENDIF.
      ENDLOOP.
    ENDIF.

* user specific ALV display
    CLEAR alv_variant.
    IF g_grid_view = c_process_view.
      CONCATENATE sy-repid '_PROCESS_VIEW'
        INTO alv_variant-report.
    ELSE.
      alv_variant-report = sy-repid.
    ENDIF.
    alv_save = 'A'.

    CALL FUNCTION 'REUSE_ALV_VARIANT_DEFAULT_GET'
      EXPORTING
        i_save     = alv_save
      CHANGING
        cs_variant = alv_variant
      EXCEPTIONS
        not_found  = 0.

* sort output (BPM)
    REFRESH lt_sort.
    IF g_grid_view = c_process_view AND alv_variant-variant IS INITIAL.
      DATA: lv_i LIKE ls_sort-spos.

      lv_i = 1.

      CLEAR ls_sort.
      ls_sort-spos = lv_i.
      lv_i = lv_i + 1.
      ls_sort-fieldname = 'WI_ID'.
      ls_sort-up = 'X'.
      APPEND ls_sort TO lt_sort.

      CLEAR ls_sort.
      ls_sort-spos = lv_i.
      lv_i = lv_i + 1.
      ls_sort-fieldname = 'DIRPARTY'.
      ls_sort-up = 'X'.
      APPEND ls_sort TO lt_sort.

      CLEAR ls_sort.
      ls_sort-spos = lv_i.
      lv_i = lv_i + 1.
      ls_sort-fieldname = 'DIRSERVICE'.
      ls_sort-up = 'X'.
      APPEND ls_sort TO lt_sort.

      CLEAR ls_sort.
      ls_sort-spos = lv_i.
      lv_i = lv_i + 1.
      ls_sort-fieldname = 'INITDATE'.
      ls_sort-up = 'X'.
      APPEND ls_sort TO lt_sort.

      CLEAR ls_sort.
      ls_sort-spos = lv_i.
      lv_i = lv_i + 1.
      ls_sort-fieldname = 'INITTIME'.
      ls_sort-up = 'X'.
      APPEND ls_sort TO lt_sort.
    ELSEIF alv_variant-variant IS INITIAL.

      CLEAR ls_sort.
      ls_sort-spos = '1'.
      ls_sort-fieldname = 'INITDATE'.
      ls_sort-up = 'X'.
      APPEND ls_sort TO lt_sort.

      CLEAR ls_sort.
      ls_sort-spos = '2'.
      ls_sort-fieldname = 'INITTIME'.
      ls_sort-up = 'X'.
      APPEND ls_sort TO lt_sort.

    ENDIF.

    CALL METHOD exclude_toolbar_func.

* display the message list
    CALL METHOD msglist->set_table_for_first_display
      EXPORTING
        is_layout                     = gs_layout
        it_toolbar_excluding          = gt_ui_func
        is_variant                    = alv_variant
        i_save                        = alv_save
      CHANGING
        it_fieldcatalog               = gt_fieldcat
        it_outtab                     = gt_msgtab_ext
        it_sort                       = lt_sort
      EXCEPTIONS
        invalid_parameter_combination = 1
        program_error                 = 2
        too_many_lines                = 3
        OTHERS                        = 4.
    IF sy-subrc = 3.
      MESSAGE s100(xms_adm) WITH TEXT-e03.
    ELSEIF sy-subrc <> 0.
      MESSAGE s100(xms_adm) WITH TEXT-e04.
    ENDIF.

*   After initial setup of field catalog merged with defaul variant
*   it has to be checked which of the LMS attribute fields have to be
*   suppressed as they will have no content and therefore are not needed
    IF lv_tabix_1 < 9.
      msglist->get_frontend_fieldcatalog( IMPORTING et_fieldcatalog = gt_fieldcat ).
      WHILE lv_tabix_1 < 9.
        lv_tabix_1 = lv_tabix_1 + 1.
        lv_comp_name_ext = |AT{ lv_tabix_1 }|.
        READ TABLE gt_fieldcat ASSIGNING <fieldcat> WITH KEY fieldname = lv_comp_name_ext.
        IF sy-subrc = 0. "Simply skip if assignment failure
          <fieldcat>-no_out = 'X'.
        ENDIF.
      ENDWHILE.
      msglist->set_frontend_fieldcatalog( gt_fieldcat ).
    ENDIF.

    IF no_grid_refresh <> 'X'.
* trigger sorting for BPM view
      CALL METHOD msglist->refresh_table_display.
      IF sy-subrc <> 0.
*           MESSAGE ID SY-MSGID TYPE SY-MSGTY NUMBER SY-MSGNO
*                      WITH SY-MSGV1 SY-MSGV2 SY-MSGV3 SY-MSGV4.
      ENDIF.
    ENDIF.
    FREE lt_sort.
    CALL METHOD display_text.

  ENDMETHOD.                    "CREATE_LIST

* method build_list
  METHOD build_list.

    DATA:
      lv_state_only TYPE sxmsflag
    , lv_client     LIKE sy-mandt
    , ls_sxmspemas  TYPE sxmspemas_sr
    , lt_msgguid    TYPE sxmsmguidt
    , ls_msgguid    TYPE sxmsmguid
    , lt_pids       TYPE sxms_sel_options
    , ls_pids       TYPE sxmsselopt
    , lt_back_pids  TYPE sxms_tab_sxmspid
    , ls_back_pids  TYPE sxmspid
    , wa            TYPE gt_msgguid_sel
    , lt_clients    TYPE sxmb_symandt_tab
    , lv_index      TYPE sxmsmguid
    , lv_index_count TYPE sxmxindex
    , lv_process_mode
    , l_first_ts    TYPE timestampl
    , l_exe_date    TYPE d
    , l_exe_time    TYPE t
    , l_number      TYPE i
    , lt_mstat_tab  TYPE sxmspmstat_tab
    , l_result      TYPE sxmsadminresult
    , lt_msgtab     LIKE gt_msgtab
    , ls_msgtab     LIKE LINE OF gt_msgtab
    , lt_sxmsmsglst_sorted    TYPE sxmsmsglst_sorted_tab
    , ls_sxmsmsglst_sorted    LIKE LINE OF lt_sxmsmsglst_sorted
    , ls_select     TYPE sxi_msg_select
    .
* ---
    REFRESH: gt_msgtab.

* if it's not the xmb administrator
* reduce display to the current client
    CLEAR: lv_client.
    IF gv_xmb_admin =  space.
      lv_client     =  sy-mandt.
    ELSEIF NOT ( client IS INITIAL ) .
      lv_client     =  client.
    ENDIF.

* reduce the result and display only selected messages
    SORT msgguid.
*    CLEAR lifecycl.
    REFRESH lt_msgguid.

    IF msgguid[] IS NOT INITIAL.
      LOOP AT msgguid INTO wa.
        REPLACE ALL OCCURRENCES OF '-' IN wa-low WITH ''.
        CONDENSE wa-low NO-GAPS.

        IF wa-low CO '0123456789abcdefABCDEF '.
          ls_msgguid = wa-low.
          APPEND ls_msgguid TO lt_msgguid.
* delete time fields, since only guids are relevant
          CLEAR exedate.
          CLEAR exetime.
        ENDIF.
      ENDLOOP.
      IF lt_msgguid IS INITIAL.
        MESSAGE i113(xms_adm) DISPLAY LIKE 'E'.
        EXPORT g_sel_tab FROM g_sel_tab TO MEMORY ID 'RSXMB_SEL_MSG_SEL_TAB'.
        EXIT.
      ENDIF.
    ENDIF.

*Append messages from IDoc search. For the actual implementation probably
*a cross-section will be a better approach
*    if sy-uname eq ''.
*      data: lt_idoc_msgguids type sxmsmguidt.
*
*      if idocnum is not initial or idoctype is not initial.
*        me->get_idoc_messages( importing msgguids = lt_idoc_msgguids ).
*        append lines of lt_idoc_msgguids to lt_msgguid.
*      endif.
*    endif.

*   Check whether EXTGROUP parameter supplied. This is with higher prio than other groups
    IF extgroup IS NOT INITIAL.
*     Selection by XPI Status Aggregation groups (Adjusted with Adapter Engine)
*     'ERROR', 'CANCEL', 'SCHEDULED', 'SUCCESSFUL'
      CALL FUNCTION 'SXMB_GET_STATUS_LIST_EXT'
        EXPORTING
          im_group_type = extgroup
        IMPORTING
          ex_mstat_tab  = lt_mstat_tab.
    ELSE.
      IF selstat IS NOT INITIAL AND msgstate IS NOT INITIAL.
*       selection by single status
        APPEND msgstate TO lt_mstat_tab.
      ENDIF.
      IF selstype IS NOT INITIAL AND stattype IS NOT INITIAL.
*       selection by status group
        CALL FUNCTION 'SXMB_GET_STATUS_LIST'
          EXPORTING
            im_stat_type = stattype
          IMPORTING
            ex_mstat_tab = lt_mstat_tab.
      ENDIF.
    ENDIF.
    REFRESH lt_pids.
    IF pidack IS INITIAL AND pid IS INITIAL AND msgguid IS INITIAL.
      lt_back_pids = cl_xms_persist=>get_pid( cl_xms_persist=>co_back_pid ).
      LOOP AT lt_back_pids INTO ls_back_pids.
        ls_pids-sign = 'E'.
        ls_pids-option = 'EQ'.
        ls_pids-low  = ls_back_pids.
        APPEND ls_pids TO lt_pids.
      ENDLOOP.
    ENDIF.
    IF pid IS INITIAL AND msgguid IS INITIAL.
      lt_back_pids = cl_xms_persist=>get_pid( cl_xms_persist=>co_pe_pid ).
      LOOP AT lt_back_pids INTO ls_back_pids.
        ls_pids-sign = 'E'.
        ls_pids-option = 'EQ'.
        ls_pids-low  = ls_back_pids.
        APPEND ls_pids TO lt_pids.
      ENDLOOP.
    ELSEIF pid IS NOT INITIAL.
      ls_pids-sign = 'I'.
      ls_pids-option = 'EQ'.
      ls_pids-low = pid.
      APPEND ls_pids TO lt_pids.
    ENDIF.
    ls_sxmspemas-ob_party        = sndrprty.
*      ls_sxmspemas-ob_party_type   = sndprtty.
*      ls_sxmspemas-ob_party_agency = sndprtag.
    ls_sxmspemas-ob_system       = sndrbs.
    ls_sxmspemas-ob_ns           = oifns.
    ls_sxmspemas-ob_name         = oifname.
    ls_sxmspemas-ob_operation    = ooperat.
    ls_sxmspemas-ib_party        = rcvrprty.
*      ls_sxmspemas-ib_party_type   = rcvprtty.
*      ls_sxmspemas-ib_party_agency = rcvprtag.
    ls_sxmspemas-ib_system       = rcvrbs.
    ls_sxmspemas-ib_ns           = iifns.
    ls_sxmspemas-ib_name         = iifname.
    ls_sxmspemas-ib_operation    = ioperat.

    IF lines <= 0.
      l_number = 2147483647. "max_int = 2.147.483.647
    ELSE.
      l_number = lines.
    ENDIF.

    IF lines <= 0.
      l_number = 2147483647. "max_int = 2.147.483.647
    ELSE.
      l_number = lines.
    ENDIF.

    IF g_grid_view = c_process_view.
*        REFRESH lt_pids. "unclear if this is necessary
      lv_process_mode = '1'.
* it is necessary to select also PE_ADAPTER messages, because in case a process
* starts another one, there will be no start message for pipeline central
      DELETE lt_pids
        WHERE low = 'PE_ADAPTER'.
    ELSE.
      lv_process_mode = '0'.
    ENDIF.
* convert selection fields into selection structure
    ls_select-senddate = senddate.
    ls_select-sendtime = sendtime.
    ls_select-snd2date = snd2date.
    ls_select-snd2time = snd2time.
    ls_select-initdate = initdate.
    ls_select-inittime = inittime.
    ls_select-ini2date = ini2date.
    ls_select-ini2time = ini2time.
    ls_select-exedate = exedate.
    ls_select-exetime = exetime.
    ls_select-exe2date = exe2date.
    ls_select-exe2time = exe2time.
    ls_select-pids     = lt_pids.
    ls_select-client   = lv_client.
    ls_select-adminuser     = user.
    ls_select-adapter_type_in = adpttpin.
    ls_select-adapter_type = adapttyp.
    ls_select-adapter_state = adaptsta.
    ls_select-sender_receiver = ls_sxmspemas.
    ls_select-errcat = errcat.
    ls_select-errcode = errcode.
    ls_select-msgguid_tab = lt_msgguid.
    ls_select-msgstate_tab = lt_mstat_tab.
    ls_select-queueid = queue.
    ls_select-msg_type = msgtype.
    ls_select-errlabel = errlabel.
    IF sy-subrc <> 0.
*     message id sy-msgid type sy-msgty number sy-msgno
*                with sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
    ENDIF.
*   adjust time '24:00:00' due to error in timestamp conversion
    IF ls_select-exetime EQ '240000'.
      ADD 1 TO ls_select-exedate. ls_select-exetime = '000000'.
    ENDIF.
    IF ls_select-exe2time EQ '240000'.
      ADD 1 TO ls_select-exe2date. ls_select-exe2time = '000000'.
    ENDIF.
*
* add selection parameters from LMS
    ls_select-extr_data = get_lms_sel_crit( ).
    ls_select-use_or = opo.
    IF ls_select-extr_data IS NOT INITIAL.
      IF ( ls_select-client <> sy-mandt
         AND ls_select-client <> '   ' ).
        MESSAGE i040(xms_moni).
        EXIT.
      ENDIF.
    ENDIF.
* end of add selection parameters from LMS
    CALL FUNCTION 'SXMB_SELECT_MESSAGES_NEW'
      EXPORTING
        im_filter       = ls_select
        im_number       = l_number
        im_process_mode = lv_process_mode
      IMPORTING
        ex_msgtab       = gt_msgtab
        ex_result       = l_result
        ex_first_ts     = l_first_ts
      EXCEPTIONS
        persist_error   = 1
        OTHERS          = 2.
    IF sy-subrc <> 0.
      MESSAGE ID sy-msgid TYPE 'S' NUMBER sy-msgno DISPLAY LIKE 'E'
                WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
      EXPORT g_sel_tab FROM g_sel_tab TO MEMORY ID 'RSXMB_SEL_MSG_SEL_TAB'.
      EXIT.
    ELSE.

      " 客制化筛选
      IF zifrnam IS NOT INITIAL.
        DELETE gt_msgtab WHERE ob_name NE zifrnam AND ib_name NE zifrnam.
      ENDIF.
      IF l_result-code EQ 'too_many'.
        IF lines( gt_msgtab ) > l_number.
          CLEAR l_result.
          l_result-was_successful = '1'.
          l_result-code = ''.
          l_result-text = |已选择 { lines( gt_msgtab ) } 条消息|.
        ELSE.
          CLEAR l_result.
        ENDIF.
      ENDIF.

    ENDIF.
** if the selection criteria contain message id,
** make another try with parent msg id field set (for WS messages)
*    IF ls_select-msgguid_tab IS NOT INITIAL.
*      ls_select-parent_msg_tab = ls_select-msgguid_tab.
*      CLEAR ls_select-msgguid_tab.
**
*      CALL FUNCTION 'SXMB_SELECT_MESSAGES_NEW'
*        EXPORTING
*          im_filter       = ls_select
*          im_number       = l_number
*          im_process_mode = lv_process_mode
*        IMPORTING
*          ex_msgtab       = lt_msgtab
*          ex_result       = l_result
*          ex_first_ts     = l_first_ts
*        EXCEPTIONS
*          persist_error   = 1
*          OTHERS          = 2.
*    ENDIF.
*    IF sy-subrc <> 0.
*      MESSAGE ID sy-msgid TYPE 'S' NUMBER sy-msgno DISPLAY LIKE 'E'
*                WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
*      EXPORT g_sel_tab FROM g_sel_tab TO MEMORY ID 'RSXMB_SEL_MSG_SEL_TAB'.
*      EXIT.
*    ENDIF.
*    IF lt_msgtab IS NOT INITIAL.
*      APPEND LINES OF lt_msgtab TO gt_msgtab.
*    ENDIF.

    IF l_result-was_successful = '1'.
*     no success message - no. of messages is displyed in ALV header
*      MESSAGE s100(xms_adm) WITH l_result-text.
    ELSE.
      IF l_result-code = 'too_many'.
        CONVERT TIME STAMP l_first_ts TIME ZONE sy-zonlo INTO DATE l_exe_date TIME l_exe_time.
        MESSAGE s119(xms_adm) DISPLAY LIKE 'W' WITH lines l_exe_date l_exe_time.
      ELSE.
        MESSAGE s100(xms_adm) DISPLAY LIKE 'W' WITH l_result-text.
      ENDIF.
    ENDIF.
* test if one message is selected at all
    IF gt_msgtab[] IS INITIAL.
      MESSAGE i113(xms_adm) DISPLAY LIKE 'E'.
      EXPORT g_sel_tab FROM g_sel_tab TO MEMORY ID 'RSXMB_SEL_MSG_SEL_TAB'.
      EXIT.
    ELSE.
* select for referencing event childs
* check if childs for events are to displayed
      IF ev_chlds IS NOT INITIAL AND lt_msgguid IS NOT INITIAL.
        ls_select-ref_to_msg_tab = lt_msgguid.
        CALL FUNCTION 'SXMB_SELECT_MESSAGES_NEW'
          EXPORTING
            im_filter       = ls_select
            im_number       = l_number
            im_process_mode = lv_process_mode
          IMPORTING
            ex_msgtab       = lt_msgtab
            ex_result       = l_result
            ex_first_ts     = l_first_ts
          EXCEPTIONS
            persist_error   = 1
            OTHERS          = 2.
      ENDIF.
      IF sy-subrc = 0 AND lt_msgtab IS NOT INITIAL.
        APPEND LINES OF lt_msgtab TO gt_msgtab.
      ENDIF.
* end of select for referencing event childs
* eliminate duplicates
      SORT gt_msgtab BY msgguid pid.
      DELETE ADJACENT DUPLICATES FROM gt_msgtab
        COMPARING msgguid pid.
* add job fields (and other XI specific things)
      TRY.
          CALL METHOD cl_xms_persist_adm=>get_msg_extensions
            CHANGING
              ch_msgtab = gt_msgtab.
        CATCH cx_xms_syserr_persist INTO oref.
          MESSAGE oref TYPE 'I' DISPLAY LIKE 'E'.
      ENDTRY.

    ENDIF.
*    ELSE.
* do selection for childs, parents, acks etc, if lifecycle is selected
    IF lifecycl IS NOT INITIAL.

*     selection mode by msgguid with child and acknowledgment messages
      REFRESH lt_clients.
      IF NOT lv_client IS INITIAL.
        APPEND lv_client TO lt_clients.
      ENDIF.

* first read persist ids for message ids
      CLEAR lt_msgguid.
      LOOP AT gt_msgtab INTO ls_msgtab.
        ls_msgguid = ls_msgtab-msgguid.
        COLLECT ls_msgguid INTO lt_msgguid.
      ENDLOOP.
*
      CLEAR gt_msgtab.
      LOOP AT lt_msgguid INTO ls_msgguid.
        TRY.                    " selection by fields
            lt_sxmsmsglst_sorted = persist->read_nested_msg( im_msgguid    = ls_msgguid
                                                             im_client_tab = lt_clients ).
          CATCH cx_xms_syserr_persist INTO oref.
            MESSAGE oref TYPE 'I' DISPLAY LIKE 'E'.
            EXPORT g_sel_tab FROM g_sel_tab TO MEMORY ID 'RSXMB_SEL_MSG_SEL_TAB'.
            EXIT.
        ENDTRY.
        CLEAR lv_index.
        lv_index_count = 0.
        LOOP AT lt_sxmsmsglst_sorted INTO ls_sxmsmsglst_sorted.
          IF lv_index <> ls_sxmsmsglst_sorted-msgguid.
            lv_index = ls_sxmsmsglst_sorted-msgguid.
            lv_index_count = lv_index_count + 1.
          ENDIF.
          ls_sxmsmsglst_sorted-sortindex = lv_index_count * 100.
          CASE ls_sxmsmsglst_sorted-pid.
            WHEN 'SENDER'.
              ls_sxmsmsglst_sorted-sortindex = ls_sxmsmsglst_sorted-sortindex + 1.
            WHEN 'CENTRAL'.
              ls_sxmsmsglst_sorted-sortindex = ls_sxmsmsglst_sorted-sortindex + 3.
            WHEN 'RECEIVER'.
              ls_sxmsmsglst_sorted-sortindex = ls_sxmsmsglst_sorted-sortindex + 5.
            WHEN 'RECEIVER_BACK'.
              ls_sxmsmsglst_sorted-sortindex = ls_sxmsmsglst_sorted-sortindex + 10.
            WHEN 'CENTRAL_BACK'.
              ls_sxmsmsglst_sorted-sortindex = ls_sxmsmsglst_sorted-sortindex + 30.
            WHEN 'SENDER_BACK'.
              ls_sxmsmsglst_sorted-sortindex = ls_sxmsmsglst_sorted-sortindex + 50.
            WHEN OTHERS.
              ls_sxmsmsglst_sorted-sortindex = ls_sxmsmsglst_sorted-sortindex + 99.
          ENDCASE.
          MODIFY  lt_sxmsmsglst_sorted FROM ls_sxmsmsglst_sorted.
        ENDLOOP.
        IF sy-subrc <> 0.
          MESSAGE i113(xms_adm) DISPLAY LIKE 'E'.
          EXPORT g_sel_tab FROM g_sel_tab TO MEMORY ID 'RSXMB_SEL_MSG_SEL_TAB'.
          EXIT.
        ENDIF.
        SORT  lt_sxmsmsglst_sorted BY sortindex.
        LOOP AT lt_sxmsmsglst_sorted INTO ls_sxmsmsglst_sorted.
          MOVE-CORRESPONDING ls_sxmsmsglst_sorted TO ls_msgtab.
          APPEND ls_msgtab TO gt_msgtab.
        ENDLOOP.
      ENDLOOP.
    ENDIF.

    CALL METHOD build_display_list.

*   set/refresh queue status and outbound adapter status
    CALL METHOD me->check_list2( all_entries = '1' ).

  ENDMETHOD.                    "LCL_APPLICATION

* method build_display_list.
  METHOD build_display_list.
    TYPES: lt_indexes TYPE STANDARD TABLE OF int4 WITH DEFAULT KEY.
    TYPES: BEGIN OF lt_queue_msg,
             seq_id  TYPE srt_seq_id,
             pid     TYPE sxmspid,
             mandt   TYPE symandt,
             indexes TYPE lt_indexes,
           END OF lt_queue_msg.
    TYPES: BEGIN OF ts_msgkeys_client,
             client  TYPE symandt,
             msgkeys TYPE sxmsmsgkey_tab,
           END OF ts_msgkeys_client.
    DATA lt_msgkeys_client TYPE STANDARD TABLE OF ts_msgkeys_client WITH NON-UNIQUE DEFAULT KEY.
    FIELD-SYMBOLS <msgkeys_client> LIKE LINE OF lt_msgkeys_client.
    DATA:
       lt_msgtab_ext    LIKE gt_msgtab_ext
     , ls_msgtab        LIKE LINE OF gt_msgtab
     , l_tabix          TYPE sytabix
     , lt_pids          TYPE sxms_tab_sxmspid
     , lt_queues        TYPE cl_soap_sequence_manager=>gt_srt_t_xi_msg_queue
     , ls_queue         TYPE cl_soap_sequence_manager=>gt_srt_s_xi_msg_queue
     , lt_queue_index   TYPE HASHED TABLE OF lt_queue_msg WITH UNIQUE KEY seq_id pid mandt
     , ls_queue_msg     TYPE lt_queue_msg
     , lv_index         TYPE int4
     , ls_msgkey        LIKE LINE OF <msgkeys_client>-msgkeys
     , lt_msg_uds_map   TYPE sxmsmsg_uds_map_tab
     , lt_lms_sel_crit  TYPE sxmsdata_tupel_tab
     , ls_lms_sel_crit  LIKE LINE OF lt_lms_sel_crit
     , lv_tabix_1       TYPE num1
     , lv_comp_name_ext TYPE string
     .
    FIELD-SYMBOLS:
       <va>             TYPE csequence
     , <msgline>        LIKE LINE OF gt_msgtab_ext
     , <msg_uds>        LIKE LINE OF lt_msg_uds_map
     , <attribute>      LIKE LINE OF <msg_uds>-attributes
     .
* ---

    REFRESH gt_msgtab_ext.
** get list of pids for WS
*    CALL METHOD cl_xms_persist=>get_pid
*      EXPORTING
*        i_type = 'W'
*      RECEIVING
*        rt_pid = lt_pids.

* build displayed list
* first step: version 0 entries
    LOOP AT gt_msgtab INTO ls_msgtab.
      lv_index = sy-tabix.
      CLEAR: zw_exedate,  zw_exetime,
             zw_senddate, zw_sendtime,
             zw_initdate, zw_inittime.
      CONVERT TIME STAMP ls_msgtab-exetimest TIME ZONE sy-zonlo
        INTO DATE zw_exedate TIME zw_exetime.
      CONVERT TIME STAMP ls_msgtab-sendtimest TIME ZONE sy-zonlo
        INTO DATE zw_senddate TIME zw_sendtime.
      CONVERT TIME STAMP ls_msgtab-inittimest TIME ZONE sy-zonlo
        INTO DATE zw_initdate TIME zw_inittime.

      CLEAR gs_msgtab_ext.
      MOVE-CORRESPONDING ls_msgtab TO gs_msgtab_ext.
      gs_msgtab_ext-initdate = zw_initdate.
      gs_msgtab_ext-inittime = zw_inittime.
      gs_msgtab_ext-exedate  = zw_exedate.
      gs_msgtab_ext-exetime  = zw_exetime.
      gs_msgtab_ext-senddate   = zw_senddate.
      gs_msgtab_ext-sendtime   = zw_sendtime.
      gs_msgtab_ext-pelname    = TEXT-042.
      IF ls_msgtab-pid CS if_xms_persist_const=>co_pipeline_pattern_ws . "WS message
        gs_msgtab_ext-persist_id = ls_msgtab-msgguid.
        gs_msgtab_ext-message_id = ls_msgtab-parentmsg.
        CLEAR gs_msgtab_ext-parentmsg.
      ELSEIF ls_msgtab-pid CS if_xms_persist_const=>co_pipeline_pattern_ev. "Event
        gs_msgtab_ext-message_id = ls_msgtab-msgguid.
      ELSE. "XI message
        gs_msgtab_ext-message_id = ls_msgtab-msgguid.
      ENDIF.
* set bulk message flag
      IF ls_msgtab-gen_entry = 'M'.
        gs_msgtab_ext-bulkmessage = icon_okay.
      ELSE.
        gs_msgtab_ext-bulkmessage = icon_space.
      ENDIF.
* prepare sequence id list for retrieving long queue names
      IF  ls_msgtab-pid CS if_xms_persist_const=>co_pipeline_pattern_ev.
        gs_msgtab_ext-queuename = gs_msgtab_ext-queueint.
        gs_msgtab_ext-queuename = cl_event_mon_handling=>get_queuename_by_msgid( msgid = ls_msgtab-msgguid ).
* queuename for events
      ELSEIF ls_msgtab-pid CS if_xms_persist_const=>co_pipeline_pattern_ws.
        CLEAR ls_queue_msg.
        ls_queue-seq_id = ls_msgtab-queueguid.
        ls_queue-pid = ls_msgtab-pid.
        ls_queue-mandt = ls_msgtab-mandt.
        READ TABLE lt_queue_index WITH TABLE KEY seq_id = ls_queue-seq_id pid = ls_queue-pid mandt = ls_queue-mandt INTO ls_queue_msg.
        IF sy-subrc <> 0.
          MOVE-CORRESPONDING ls_queue TO ls_queue_msg.
          APPEND lv_index TO ls_queue_msg-indexes.
          INSERT ls_queue_msg INTO TABLE lt_queue_index.
          APPEND ls_queue TO lt_queues.
        ELSE.
          APPEND lv_index TO ls_queue_msg-indexes.
          MODIFY TABLE lt_queue_index FROM ls_queue_msg.
        ENDIF.
      ELSE.
* copy queuename from queueint field into queuename field
        gs_msgtab_ext-queuename = gs_msgtab_ext-queueint.
      ENDIF.

      IF g_grid_view = c_process_view.
* get the BPM relevant fields
        CALL METHOD get_bpm_fields
          EXPORTING
            msgline = gs_msgtab_ext
          IMPORTING
            msgtab  = lt_msgtab_ext.

        APPEND LINES OF lt_msgtab_ext TO gt_msgtab_ext.
        REFRESH lt_msgtab_ext[].
      ELSE.
        APPEND gs_msgtab_ext TO gt_msgtab_ext.
      ENDIF.
    ENDLOOP.

    IF lines( lt_queues ) > 0.
      CALL METHOD cl_soap_sequence_manager=>fill_xi_queue_name
        CHANGING
          ch_seq_queue = lt_queues.
      LOOP AT lt_queues INTO ls_queue.
        READ TABLE lt_queue_index WITH TABLE KEY seq_id = ls_queue-seq_id pid = ls_queue-pid mandt = ls_queue-mandt INTO ls_queue_msg.
        LOOP AT ls_queue_msg-indexes INTO lv_index.
          READ TABLE gt_msgtab_ext INDEX lv_index INTO gs_msgtab_ext.
          gs_msgtab_ext-queuename = ls_queue-queuename.
          MODIFY gt_msgtab_ext INDEX lv_index FROM gs_msgtab_ext.
        ENDLOOP.
      ENDLOOP.
    ENDIF.

    IF g_grid_view = c_process_view.
* check for messages without process identification
      LOOP AT gt_msgtab_ext INTO gs_msgtab_ext
        WHERE wi_id IS INITIAL
          AND dirservice IS INITIAL
          AND dirparty IS INITIAL.
        l_tabix = sy-tabix.
        READ TABLE gt_msgtab_ext ASSIGNING <msgline>
          WITH KEY ref_to_msg = gs_msgtab_ext-msgguid.
        IF sy-subrc = 0.
          gs_msgtab_ext-dirparty = <msgline>-dirparty.
          gs_msgtab_ext-dirservice = <msgline>-dirservice.
          gs_msgtab_ext-wi_id = <msgline>-wi_id.
          gs_msgtab_ext-task = <msgline>-task.
          MODIFY gt_msgtab_ext FROM gs_msgtab_ext
            INDEX l_tabix.
        ENDIF.
      ENDLOOP.
    ENDIF.

    FREE lt_msgtab_ext[].

*   Build up UDS display data:
*   If non wildcard LMS attibute names are in the search criteria read related LMS values

    lt_lms_sel_crit = get_lms_sel_crit( 'X' ). "Only non wildcard names
    IF lines( lt_lms_sel_crit ) > 0.
      LOOP AT gt_msgtab_ext ASSIGNING <msgline>.
        READ TABLE lt_msgkeys_client ASSIGNING <msgkeys_client> WITH KEY client = <msgline>-client.
        IF sy-subrc <> 0.
          APPEND INITIAL LINE TO lt_msgkeys_client ASSIGNING <msgkeys_client>.
          <msgkeys_client>-client = <msgline>-client.
        ENDIF.
        ls_msgkey-msgguid = <msgline>-msgguid.
        ls_msgkey-pid     = <msgline>-pid.
        APPEND ls_msgkey TO <msgkeys_client>-msgkeys.
      ENDLOOP.
      IF lt_msgkeys_client IS NOT INITIAL.
        LOOP AT lt_msgkeys_client ASSIGNING <msgkeys_client>.
          APPEND LINES OF cl_xms_extr_data=>get_extr_data_array( im_mandt = <msgkeys_client>-client im_msgkeys = <msgkeys_client>-msgkeys )
            TO lt_msg_uds_map.
        ENDLOOP.
        IF lt_msg_uds_map IS NOT INITIAL.
          LOOP AT gt_msgtab_ext ASSIGNING <msgline>.
            READ TABLE lt_msg_uds_map ASSIGNING <msg_uds>
                       WITH KEY msgkey-msgguid = <msgline>-msgguid msgkey-pid = <msgline>-pid.
            IF sy-subrc = 0.
              LOOP AT lt_lms_sel_crit INTO ls_lms_sel_crit.
                IF sy-tabix > 9.
                  EXIT.
                ENDIF.
                lv_tabix_1 = sy-tabix.
                lv_comp_name_ext = |AT{ lv_tabix_1 }|.
                ASSIGN COMPONENT lv_comp_name_ext OF STRUCTURE <msgline> TO <va>.
                CHECK sy-subrc = 0. "Simply skip if assignment failure
                LOOP AT <msg_uds>-attributes ASSIGNING <attribute> WHERE name = ls_lms_sel_crit-name.
                  IF <va> IS INITIAL.
                    <va> = |{ <attribute>-value }|.
                  ELSE.
                    <va> = |{ <va> } \| { <attribute>-value }|.
                  ENDIF.
                ENDLOOP.
              ENDLOOP.
            ENDIF.
          ENDLOOP.
        ENDIF.
      ENDIF.
    ENDIF.

    " 获取接口文本
    SELECT FROM sproxdat
      FIELDS
       ifr_name
      ,ifr_text
      FOR ALL ENTRIES IN @gt_msgtab
      WHERE ( ifr_name EQ @gt_msgtab-ob_name OR
              ifr_name EQ @gt_msgtab-ib_name )
        AND object1 EQ 'CLAS'
      INTO TABLE @DATA(lt_sproxdat).
    SORT lt_sproxdat BY ifr_name.

    DATA im_clustkey TYPE sxmsclustkey.
    DATA ex_res      TYPE sxmsrest.
    DATA ex_xres     TYPE  sxmsxrest.
    DATA ex_ns       TYPE sxmsnst.
    DATA im_mandt    TYPE symandt.
    DATA wa_clur     TYPE sxmsclur.
    DATA xml_str     TYPE string.
    DATA lv_pos_b    TYPE i.
    DATA lv_pos_e    TYPE i.
    DATA lv_length   TYPE i.
    LOOP AT gt_msgtab_ext ASSIGNING FIELD-SYMBOL(<fs_msgtab_ext>).

      " 接口文本
      IF <fs_msgtab_ext>-ob_name IS NOT INITIAL.
        READ TABLE lt_sproxdat INTO DATA(ls_sproxdat)
        WITH KEY ifr_name = <fs_msgtab_ext>-ob_name
                 BINARY SEARCH.
        IF sy-subrc EQ 0.
          <fs_msgtab_ext>-ifr_text = ls_sproxdat-ifr_text.
        ENDIF.
      ENDIF.

      " 接口文本
      IF <fs_msgtab_ext>-ib_name IS NOT INITIAL.
        READ TABLE lt_sproxdat INTO ls_sproxdat
        WITH KEY ifr_name = <fs_msgtab_ext>-ib_name
                 BINARY SEARCH.
        IF sy-subrc EQ 0.
          <fs_msgtab_ext>-ifr_text = ls_sproxdat-ifr_text.
        ENDIF.
      ENDIF.

      " 关联消息号
      IF <fs_msgtab_ext>-msgguid IS NOT INITIAL.
        <fs_msgtab_ext>-assocmsgguid = <fs_msgtab_ext>-msgguid.
        <fs_msgtab_ext>-assocstep = 1.
        IF <fs_msgtab_ext>-pid EQ 'RECEIVER'.
          IF <fs_msgtab_ext>-ref_to_msg IS NOT INITIAL.
            <fs_msgtab_ext>-assocmsgguid = <fs_msgtab_ext>-ref_to_msg.
            <fs_msgtab_ext>-assocstep = 2.
          ENDIF.
        ELSEIF <fs_msgtab_ext>-pid EQ 'SENDER'.
          IF <fs_msgtab_ext>-ref_to_msg IS NOT INITIAL.
            <fs_msgtab_ext>-assocmsgguid = <fs_msgtab_ext>-ref_to_msg.
            <fs_msgtab_ext>-assocstep = 2.
          ENDIF.
        ENDIF.
      ENDIF.

      " 客户字段
      CLEAR im_clustkey.
      CLEAR ex_res.
      CLEAR ex_xres.
      CLEAR ex_ns.
      CLEAR im_mandt.
      CLEAR wa_clur.
      CLEAR xml_str.
      CLEAR lv_pos_b.
      CLEAR lv_pos_e.
      CLEAR lv_length.
      im_clustkey-msgguid = <fs_msgtab_ext>-msgguid.
      im_clustkey-pid     = <fs_msgtab_ext>-pid.
      im_mandt = <fs_msgtab_ext>-client.
      IMPORT lt_res TO ex_res lt_xres TO ex_xres lt_ns TO ex_ns FROM DATABASE sxmsclur(is) TO wa_clur CLIENT im_mandt ID im_clustkey.
      READ TABLE ex_xres INTO DATA(es_xres) INDEX 1.
      IF sy-subrc = 0.
        "XML报文解码
        xml_str = cl_abap_codepage=>convert_from( source = es_xres-rescontent ).

        " 消息类型
        IF <fs_msgtab_ext>-pid EQ 'RECEIVER'.
          CLEAR lv_pos_b.
          CLEAR lv_pos_e.
          CLEAR lv_length.
          SEARCH xml_str FOR '<TYPE>'.
          IF sy-subrc = 0.
            lv_pos_b = sy-fdpos + 6.
            SEARCH xml_str FOR '</TYPE>'.
            IF sy-subrc = 0.
              lv_pos_e = sy-fdpos.
              lv_length = lv_pos_e - lv_pos_b.
              <fs_msgtab_ext>-cust_mtype = xml_str+lv_pos_b(lv_length).
            ENDIF.
          ENDIF.
        ENDIF.

        " 消息文本
        IF <fs_msgtab_ext>-pid EQ 'RECEIVER'.
          CLEAR lv_pos_b.
          CLEAR lv_pos_e.
          CLEAR lv_length.
          SEARCH xml_str FOR '<MSG>'.
          IF sy-subrc = 0.
            lv_pos_b = sy-fdpos + 5.
            SEARCH xml_str FOR '</MSG>'.
            IF sy-subrc = 0.
              lv_pos_e = sy-fdpos.
              lv_length = lv_pos_e - lv_pos_b.
              <fs_msgtab_ext>-cust_msg = xml_str+lv_pos_b(lv_length).
            ENDIF.
          ENDIF.
        ENDIF.

        " OA流程ID
        IF <fs_msgtab_ext>-pid EQ 'SENDER'
        AND ( <fs_msgtab_ext>-ob_name EQ 'SI_S4_OA007_OUT_SYN' OR
              <fs_msgtab_ext>-ob_name EQ 'SI_S4_OA006_OUT_SYN' ).

          " 请求消息处理
          IF <fs_msgtab_ext>-ob_name EQ 'SI_S4_OA007_OUT_SYN'
           AND <fs_msgtab_ext>-ib_name IS INITIAL.

            CLEAR lv_pos_b.
            CLEAR lv_pos_e.
            CLEAR lv_length.
            SEARCH xml_str FOR '<requestName>'.
            IF sy-subrc = 0.
              lv_pos_b = sy-fdpos + 13.
              SEARCH xml_str FOR '</requestName>'.
              IF sy-subrc = 0.
                lv_pos_e = sy-fdpos.
                lv_length = lv_pos_e - lv_pos_b.
                DATA(lv_requestname) = xml_str+lv_pos_b(lv_length).
              ENDIF.
            ENDIF.

            CLEAR lv_pos_b.
            CLEAR lv_pos_e.
            CLEAR lv_length.
            SEARCH xml_str FOR '<workflowId>'.
            IF sy-subrc = 0.
              lv_pos_b = sy-fdpos + 12.
              SEARCH xml_str FOR '</workflowId>'.
              IF sy-subrc = 0.
                lv_pos_e = sy-fdpos.
                lv_length = lv_pos_e - lv_pos_b.
                DATA(lv_workflowid) = xml_str+lv_pos_b(lv_length).
              ENDIF.
            ENDIF.

            <fs_msgtab_ext>-cust_msg = |已触发推送OA流程，工作流程编号：{ lv_workflowid }，工作流程名称：{ lv_requestname }|.

          ENDIF.

          " 响应消息处理
          IF <fs_msgtab_ext>-ib_name IS NOT INITIAL.

            CLEAR lv_pos_b.
            CLEAR lv_pos_e.
            CLEAR lv_length.
            SEARCH xml_str FOR '<code>'.
            IF sy-subrc = 0.
              lv_pos_b = sy-fdpos + 6.
              SEARCH xml_str FOR '</code>'.
              IF sy-subrc = 0.
                lv_pos_e = sy-fdpos.
                lv_length = lv_pos_e - lv_pos_b.
                <fs_msgtab_ext>-cust_mtype = xml_str+lv_pos_b(lv_length).
              ENDIF.
            ENDIF.

            IF <fs_msgtab_ext>-cust_mtype EQ 'SUCCESS'
            AND <fs_msgtab_ext>-ib_name EQ 'SI_S4_OA007_OUT_SYN'.
              CLEAR lv_pos_b.
              CLEAR lv_pos_e.
              CLEAR lv_length.
              SEARCH xml_str FOR '<requestid>'.
              IF sy-subrc = 0.
                lv_pos_b = sy-fdpos + 11.
                SEARCH xml_str FOR '</requestid>'.
                IF sy-subrc = 0.
                  lv_pos_e = sy-fdpos.
                  lv_length = lv_pos_e - lv_pos_b.
                  <fs_msgtab_ext>-cust_msg = |流程创建成功，OA流程编号：{ xml_str+lv_pos_b(lv_length) }|.
                ENDIF.
              ENDIF.
            ENDIF.

            IF <fs_msgtab_ext>-ib_name EQ 'SI_S4_OA006_OUT_SYN'.
              CLEAR lv_pos_b.
              CLEAR lv_pos_e.
              CLEAR lv_length.
              SEARCH xml_str FOR '<msg>'.
              IF sy-subrc = 0.
                lv_pos_b = sy-fdpos + 5.
                SEARCH xml_str FOR '</msg>'.
                IF sy-subrc = 0.
                  lv_pos_e = sy-fdpos.
                  lv_length = lv_pos_e - lv_pos_b.
                  <fs_msgtab_ext>-cust_msg = xml_str+lv_pos_b(lv_length).
                ENDIF.
              ENDIF.
            ENDIF.

          ENDIF.

        ENDIF.

      ENDIF.

    ENDLOOP.

  ENDMETHOD.                    "LCL_APPLICATION

* method display_list
  METHOD display_list.
*   IMPORTING filtered_entries TYPE lvc_t_fidx OPTIONAL,
*             no_grid_refresh TYPE c OPTIONAL,
    DATA:
        lv_tabix        LIKE sy-tabix
      , lv_linecolor(4)
      , lv_msgguid      TYPE sxmsmguid
      , ls_stable       TYPE lvc_s_stbl
      , ls_msgtab       LIKE LINE OF gt_msgtab
      .

* update the version information (delete and insert)
    IF init_vers <> ' '.
      CLEAR gs_verstab.
      LOOP AT gt_msgtab_ext INTO gs_msgtab_ext.
        IF gs_msgtab_ext-expanded = 'X' AND
           gs_msgtab_ext-version  = 0.
          line_no = sy-tabix.
          CALL METHOD get_version.
        ENDIF.
      ENDLOOP.
    ENDIF.

**  set/refresh queue status and outbound adapter status
*   call moved to method build_list
*    CALL METHOD me->check_list2( all_entries = '1' ).

* now sort the result by message guid
    SORT gt_msgtab BY msgguid pid.
    CLEAR: lv_msgguid.
* delete no longer existing entries from the displayed list
    LOOP AT gt_msgtab_ext INTO gs_msgtab_ext.
      lv_tabix = sy-tabix.
      READ TABLE filtered_entries
        FROM lv_tabix
        TRANSPORTING NO FIELDS.
      IF sy-subrc = 0.
* filter on the current entrie -> color needs not to be changed
        CONTINUE.
      ENDIF.
      READ TABLE gt_msgtab INTO ls_msgtab
        WITH KEY msgguid = gs_msgtab_ext-msgguid
                 pid     = gs_msgtab_ext-pid
        BINARY SEARCH.

      IF sy-subrc <> 0.
        DELETE gt_msgtab_ext INDEX lv_tabix.
        CONTINUE.
      ENDIF.
* switch line display with message id
* mb: no acks/childs
*      if lifecycl is initial.
*        if gs_msgtab_ext-msgguid <> lv_msgguid.
*          if lv_linecolor = 'C000'.
*            lv_linecolor  = 'C200'.
*          else.
*            lv_linecolor  = 'C000'.
*          endif.
*        endif.
*        lv_msgguid = gs_msgtab_ext-msgguid.
*        gs_msgtab_ext-linecolor = lv_linecolor.
*      else.
*        if gs_msgtab_ext-pid cs 'BACK'.
*          gs_msgtab_ext-linecolor = 'C400'.
*        elseif not gs_msgtab_ext-parentmsg is initial.
*          gs_msgtab_ext-linecolor = 'C200'.
*        else.
*          gs_msgtab_ext-linecolor = 'C000'.
*        endif.
*
*      endif.
*      modify gt_msgtab_ext from gs_msgtab_ext index lv_tabix.
    ENDLOOP.

    REFRESH: gt_eoref_int, gt_eoref_out.

* km:  fix issue with random alternative colouring, when pressing "Refresh"
    LOOP AT gt_msgtab_ext INTO gs_msgtab_ext.
      lv_tabix = sy-tabix.
*        do not touch any other colours, except C000 and C200
      IF  gs_msgtab_ext-linecolor = 'C000' OR  gs_msgtab_ext-linecolor = 'C200' OR  gs_msgtab_ext-linecolor IS INITIAL.
        IF ( lv_tabix MOD 2 ) EQ 0. " check for even or odd line index
          gs_msgtab_ext-linecolor = 'C000'.
        ELSE.
          gs_msgtab_ext-linecolor = 'C200'.
        ENDIF.
      ENDIF.
      MODIFY gt_msgtab_ext FROM gs_msgtab_ext INDEX lv_tabix.
    ENDLOOP.
* end fix for colouring issue

    ls_stable-row = 'X'.
    ls_stable-col = 'X'.
    IF no_grid_refresh <> 'X'.
      CALL METHOD msglist->refresh_table_display
        EXPORTING
          is_stable      = ls_stable
          i_soft_refresh = 'X'
*       EXCEPTIONS
*         FINISHED       = 1
*         others         = 2
        .
      IF sy-subrc <> 0.
*           MESSAGE ID SY-MSGID TYPE SY-MSGTY NUMBER SY-MSGNO
*                      WITH SY-MSGV1 SY-MSGV2 SY-MSGV3 SY-MSGV4.
      ENDIF.
    ENDIF.
  ENDMETHOD.                    "LCL_APPLICATION

* method display_status
  METHOD display_status.
    DATA: l_icon          TYPE tv_image.
* set status
    LOOP AT gt_msgtab_ext INTO gs_msgtab_ext.

      CALL METHOD display_status_single
        CHANGING
          msgtab = gs_msgtab_ext.
      MODIFY gt_msgtab_ext FROM gs_msgtab_ext.

    ENDLOOP.
  ENDMETHOD.                    "LCL_APPLICATION

* method refresh
  METHOD refresh.
    CALL METHOD msglist->refresh_table_display.
    CALL METHOD display_text.
  ENDMETHOD.                    "LCL_APPLICATION

* method get_selected_row
  METHOD get_selected_row.

    DATA: lt_index_rows TYPE lvc_t_row,
          lt_row_no     TYPE lvc_t_roid,
          gs_row_no     TYPE lvc_s_roid.

* read the specified row
    CALL METHOD msglist->get_selected_rows
      IMPORTING
        et_index_rows = lt_index_rows
        et_row_no     = lt_row_no.

    IF sy-subrc = 0.
      init_vers = 'X'.
      LOOP AT lt_row_no INTO gs_row_no.
        line_no = gs_row_no-row_id.

        READ TABLE gt_msgtab_ext INTO gs_msgtab_ext INDEX line_no.
        IF sy-subrc = 0.
          IF NOT ( gs_msgtab_ext-version IS INITIAL ) .
            MESSAGE s100(xms_adm)
              DISPLAY LIKE 'E' WITH TEXT-e02.
          ELSE.
            LOOP AT gt_msgtab_ext INTO gs_msgtab_ext
              WHERE msgguid = gs_msgtab_ext-msgguid
              AND   version = 0.
              line_no = sy-tabix.
              gs_msgtab_ext-expanded = 'X'.

              MODIFY gt_msgtab_ext FROM gs_msgtab_ext.
            ENDLOOP.
          ENDIF.
          CALL METHOD display_version.
        ENDIF.
      ENDLOOP.

    ENDIF.

  ENDMETHOD.                    "LCL_APPLICATION

* method compare_versions
  METHOD compare_versions.

    DATA: lt_index_rows TYPE lvc_t_row,
          lt_row_no     TYPE lvc_t_roid,
          gs_row_no     TYPE lvc_s_roid.

* read the specified row
    CALL METHOD msglist->get_selected_rows
      IMPORTING
        et_index_rows = lt_index_rows
        et_row_no     = lt_row_no.

    READ TABLE lt_row_no INDEX 1 TRANSPORTING NO FIELDS.

    IF sy-subrc = 0.
      LOOP AT lt_row_no INTO gs_row_no.
* check, if functionality was processed for current message ID (BPM)
        CLEAR gv_msgguid.
        READ TABLE gt_msgtab_ext INTO gs_msgtab_ext
          INDEX gs_row_no-row_id
          TRANSPORTING msgguid.
        IF sy-subrc = 0.
          gv_msgguid = gs_msgtab_ext-msgguid.
          READ TABLE gt_processed_msg
            WITH KEY msgguid = gv_msgguid
            TRANSPORTING NO FIELDS.
          IF sy-subrc = 0.
* already executed
            CONTINUE.
          ENDIF.
        ENDIF.
        CALL METHOD invoke_comp_vers
          EXPORTING
            line_no = gs_row_no-row_id.
* remember message ID's for which the functionality was executed (BPM)
        IF NOT gv_msgguid IS INITIAL.
          gs_processed_msg-msgguid = gv_msgguid.
          APPEND gs_processed_msg TO gt_processed_msg.
        ENDIF.
      ENDLOOP.
    ELSE.
      MESSAGE s034(xms_adm) DISPLAY LIKE 'E'.
    ENDIF.
* free memory (BPM)
    FREE gt_processed_msg[].
  ENDMETHOD.                    "LCL_APPLICATION

* method show_adapter_moni
  METHOD show_adapter_moni.

    DATA: lt_index_rows TYPE lvc_t_row,
          lt_row_no     TYPE lvc_t_roid,
          gs_row_no     TYPE lvc_s_roid.

* read the specified row
    CALL METHOD msglist->get_selected_rows
      IMPORTING
        et_index_rows = lt_index_rows
        et_row_no     = lt_row_no.
    READ TABLE lt_row_no INDEX 1 TRANSPORTING NO FIELDS.
    IF sy-subrc = 0.
      LOOP AT lt_row_no INTO gs_row_no.
        CALL METHOD invoke_adapter_moni
          EXPORTING
            direction = direction
            line_no   = gs_row_no-row_id.
      ENDLOOP.
    ELSE.
      MESSAGE s034(xms_adm) DISPLAY LIKE 'E'.
    ENDIF.

  ENDMETHOD.                    "LCL_APPLICATION

* method show_queue_moni
  METHOD show_queue_moni.

    DATA: lt_index_rows TYPE lvc_t_row,
          lt_row_no     TYPE lvc_t_roid,
          gs_row_no     TYPE lvc_s_roid.

* read the specified row
    CALL METHOD msglist->get_selected_rows
      IMPORTING
        et_index_rows = lt_index_rows
        et_row_no     = lt_row_no.
    READ TABLE lt_row_no INDEX 1 TRANSPORTING NO FIELDS.
    IF sy-subrc = 0.
      LOOP AT lt_row_no INTO gs_row_no.
        CALL METHOD invoke_queue_moni
          EXPORTING
            line_no = gs_row_no-row_id.
      ENDLOOP.
    ELSE.
      MESSAGE s034(xms_adm) DISPLAY LIKE 'E'.
    ENDIF.

  ENDMETHOD.                    "LCL_APPLICATION

* method show_sequence_moni
  METHOD show_sequence_moni.

    DATA: lt_index_rows TYPE lvc_t_row,
          lt_row_no     TYPE lvc_t_roid,
          gs_row_no     TYPE lvc_s_roid.

* read the specified row
    CALL METHOD msglist->get_selected_rows
      IMPORTING
        et_index_rows = lt_index_rows
        et_row_no     = lt_row_no.
    READ TABLE lt_row_no INDEX 1 TRANSPORTING NO FIELDS.
    IF sy-subrc = 0.
      LOOP AT lt_row_no INTO gs_row_no.
        CALL METHOD invoke_sequence_moni
          EXPORTING
            line_no = gs_row_no-row_id.
      ENDLOOP.
    ELSE.
      MESSAGE s034(xms_adm) DISPLAY LIKE 'E'.
    ENDIF.

  ENDMETHOD.                    "LCL_APPLICATION
* method get_event_info
  METHOD get_event_info.
    DATA:
       lt_index_rows TYPE lvc_t_row
     , lt_row_no     TYPE lvc_t_roid
     , gs_row_no     TYPE lvc_s_roid
     , l_mtab        TYPE ttab_srt_events
     , wa_mtab       TYPE srt_events
     , wa            TYPE gt_msgguid_sel
     , lt_msgguid    TYPE TABLE OF gt_msgguid_sel
   .
* ---
* read the specified row
    CALL METHOD msglist->get_selected_rows
      IMPORTING
        et_index_rows = lt_index_rows
        et_row_no     = lt_row_no.
    READ TABLE lt_row_no INDEX 1 TRANSPORTING NO FIELDS.
    REFRESH lt_msgguid.
    wa-sign = 'I'.
    wa-option = 'EQ'.
    IF sy-subrc = 0.
      LOOP AT lt_row_no INTO gs_row_no.
        READ TABLE gt_msgtab_ext INTO gs_msgtab_ext INDEX gs_row_no-row_id.
        IF sy-subrc = 0.
          CLEAR l_mtab.
          l_mtab = cl_event_mon_handling=>get_overview_of_event(
            msgid = gs_msgtab_ext-msgguid ).
          LOOP AT l_mtab INTO wa_mtab.
            wa-low = wa_mtab-msg_id.
            APPEND wa TO lt_msgguid.
          ENDLOOP.
        ENDIF.
      ENDLOOP.
      CALL SCREEN 300.
    ENDIF.
*    if lt_msgguid is not initial.
*      submit rsxmb_select_messages
*        with default = space
*        with process = 'X'
*        with msgguid  in lt_msgguid
*        with lifecycl = 'X'
*        with ev_chlds = ' '
*        and return.
*    endif.
  ENDMETHOD.                    "get_event_info

* method get_lms_sel_crit
  METHOD get_lms_sel_crit.
    DATA lv_data LIKE LINE OF rt_sel_crit.

* add selection parameters from LMS
    DEFINE add_attr_param.
      IF &1 IS NOT INITIAL.
        lv_data-name = &1.
        lv_data-value = &2.
        IF only_full_qualified_names IS INITIAL OR lv_data-name NA '*'.
          APPEND lv_data TO rt_sel_crit.
        ENDIF.
      ELSE.
        IF &2 IS NOT INITIAL.
          lv_data-name = '*'.
          lv_data-value = &2.
          IF only_full_qualified_names IS INITIAL.
            APPEND lv_data TO rt_sel_crit.
          ENDIF.
        ENDIF.
      ENDIF.
      CLEAR lv_data.
    END-OF-DEFINITION.
* ---
    add_attr_param at1 va1.
    add_attr_param at2 va2.
    add_attr_param at3 va3.
    add_attr_param at4 va4.
    add_attr_param at5 va5.
  ENDMETHOD.                    "get_lms_attr

* method show_lms_extr
  METHOD show_lms_extr.

    DATA:
      lt_index_rows TYPE lvc_t_row
    , lt_row_no     TYPE lvc_t_roid
    , gs_row_no     TYPE lvc_s_roid
    , itab          TYPE sxmsdata_tupel_tab
    , l_headertext  TYPE char70
    , l_esc         TYPE int4
    , l_allowed     TYPE sxmsflag.
    .
* ---
* read the specified row
    CALL METHOD msglist->get_selected_rows
      IMPORTING
        et_index_rows = lt_index_rows
        et_row_no     = lt_row_no.
    READ TABLE lt_row_no INDEX 1 TRANSPORTING NO FIELDS.
    l_esc = 0.
    IF sy-subrc = 0.
      LOOP AT lt_row_no INTO gs_row_no.
        IF l_esc = 0. "stay in loop ?
          READ TABLE gt_msgtab_ext INTO gs_msgtab_ext INDEX gs_row_no-row_id.
          IF sy-subrc = 0.
            CLEAR itab.
            itab = cl_xms_extr_data=>get_extr_data(
              im_msgguid = gs_msgtab_ext-msgguid
              im_pid     = gs_msgtab_ext-pid
              im_mandt   = gs_msgtab_ext-mandt ).
* right now do not consider this : im_location =
            IF itab IS NOT INITIAL.
*             check whether display of payload attributes is authorized
*             1. check full authorization for activity field
              display_payload_check( EXPORTING p_activity = '*'
                                               p_master   = gs_msgtab_ext
                                     IMPORTING p_allowed  = l_allowed ).
              IF l_allowed EQ space.
*               2. check deny payload display autorization
                display_payload_check( EXPORTING p_activity = '96'
                                                 p_master   = gs_msgtab_ext
                                       IMPORTING p_allowed  = l_allowed ).
                IF l_allowed NE space.
*                 payload display denied - clear allow flag
                  CLEAR l_allowed.
                ELSE.
*                 3. if not denied - check allow payload display autorization
                  display_payload_check( EXPORTING p_activity = '29'
                                                   p_master   = gs_msgtab_ext
                                         IMPORTING p_allowed  = l_allowed ).
                ENDIF.
              ENDIF.
              IF l_allowed = abap_false.
                MESSAGE s304(xms_adm) DISPLAY LIKE 'E'.
                RETURN.
              ENDIF.
*             display the extracted data
*              l_headertext = gs_msgtab_ext-msgguid.
              CALL FUNCTION 'SXMB_EXTRACT_SHOW'
                EXPORTING
                  tab         = itab
                  header_text = l_headertext
                IMPORTING
                  escape      = l_esc.
            ELSE.
* no attributes found
              MESSAGE i222(xms_adm).
            ENDIF.
          ENDIF.
        ELSE.  " no . leave loop
          CONTINUE.
        ENDIF.
      ENDLOOP.
    ELSE.
      MESSAGE s034(xms_adm) DISPLAY LIKE 'E'.
    ENDIF.
  ENDMETHOD.                    "show_lms_extr

* method invoke_adapter_moni
  METHOD invoke_adapter_moni.
    DATA: lv_eoref           TYPE sxmsguid,
          lv_msgid_c         TYPE sysuuid_c,
          lb_feh_badi        TYPE REF TO sxms_to_feh_badi,
          lt_msgguid_tab     TYPE sxmsmguidt,
          lv_fallback_called TYPE abap_bool.

    IF ( direction = 'O' AND gs_msgtab_ext-adapt_typ   IS INITIAL ) OR
       ( direction = 'I' AND gs_msgtab_ext-adapt_tp_i  IS INITIAL ).
*     no action
      EXIT.
    ENDIF.

    REFRESH: sel_t.

    READ TABLE gt_msgtab_ext INTO gs_msgtab_ext INDEX line_no.
    IF ( direction = 'O' AND
             gs_msgtab_ext-adapt_typ = 'IDOC' AND
             gs_msgtab_ext-eo_refid_o = if_xms_message_xmb=>co_handle_type_trfc ) OR
           ( direction = 'I' AND
             gs_msgtab_ext-adapt_tp_i = 'IDOC' ).
      SUBMIT idx_show_message
        WITH direct = ' '
        WITH msgid = gs_msgtab_ext-msgguid
        WITH credate BETWEEN  gs_msgtab_ext-senddate AND gs_msgtab_ext-senddate
        AND RETURN.                                      "#EC CI_SUBMIT

    ELSEIF ( direction = 'I' AND
              ( gs_msgtab_ext-adapt_tp_i = cl_xms_internal_attributes=>co_val_adapter_process_engine OR
* for synch /asynch bridge
             gs_msgtab_ext-adapt_tp_i = cl_xms_internal_attributes=>co_val_adapter_syn_asyn_bridge ) AND
              gs_msgtab_ext-eo_refid_i = if_xms_message_xmb=>co_handle_type_msgid ).
      IF gv_central = 'X'.
        lv_eoref = gs_msgtab_ext-eo_refvl_i.
        CALL FUNCTION 'SWF_XI_MESSAGE_PROCESSES_SHOW'
          EXPORTING
            im_msgguid = lv_eoref.
      ELSE.
        MESSAGE i100(xms_adm) WITH TEXT-154.
      ENDIF.
    ELSEIF ( direction = 'O' AND
              ( gs_msgtab_ext-adapt_typ = cl_xms_internal_attributes=>co_val_adapter_process_engine OR
* for synch /asynch bridge
              gs_msgtab_ext-adapt_typ = cl_xms_internal_attributes=>co_val_adapter_syn_asyn_bridge ) AND
              gs_msgtab_ext-eo_refid_o = if_xms_message_xmb=>co_handle_type_msgid ).
      IF gv_central = 'X'.
        lv_eoref = gs_msgtab_ext-eo_refvl_o.
        CALL FUNCTION 'SWF_XI_MESSAGE_PROCESSES_SHOW'
          EXPORTING
            im_msgguid = lv_eoref.
      ELSE.
        MESSAGE i100(xms_adm) WITH TEXT-154.
      ENDIF.
    ELSEIF direction = 'O' AND
      ( gs_msgtab_ext-adapt_typ  = 'PROXY' AND
        gs_msgtab_ext-adapt_stat IS NOT INITIAL )."= cl_xms_persist=>if_xms_persist_const~co_stat_adap_error ).
      CLEAR lt_msgguid_tab.
      APPEND gs_msgtab_ext-msgguid TO lt_msgguid_tab.
      GET BADI lb_feh_badi.
      CALL BADI lb_feh_badi->call_feh
        EXPORTING
          msgguid_tab     = lt_msgguid_tab
        IMPORTING
          fallback_called = lv_fallback_called.
      IF lv_fallback_called EQ abap_true.
        MESSAGE s161(xms_moni).
      ELSE.
        MESSAGE s160(xms_moni).
      ENDIF.
*      try.
*          call function 'ECH_PP_OA_DISPLAY_LIST'.
*        catch cx_sy_dyn_call_illegal_func.
*          message s151(xms_adm).
*      endtry.
    ELSEIF ( direction = 'O' AND
             gs_msgtab_ext-adapt_typ = cl_xms_internal_attributes=>co_val_adapter_ws ) OR
             direction = 'I' AND
             gs_msgtab_ext-adapt_tp_i = cl_xms_internal_attributes=>co_val_adapter_ws.
*     WS Outbound/Inbound adapter - start SRT_MONI for WS Message-ID
      lv_msgid_c = gs_msgtab_ext-msgguid.
      CHECK lv_msgid_c CO '0123456789abcdefABCDEF'. " check it's a real GUID
      SUBMIT srt_message_moni_exec
        WITH pm_mid = lv_msgid_c
        AND RETURN.
    ELSE.
      MESSAGE s036(xms_adm) DISPLAY LIKE 'W'.
    ENDIF.

  ENDMETHOD.                    "LCL_APPLICATION

* method invoke_queue_moni
  METHOD invoke_queue_moni.
    DATA:            lv_queue          TYPE trfcqnam.
    DATA:
      sel_s TYPE rsparams,                                  "#EC NEEDED
      sel_t TYPE STANDARD TABLE OF rsparams.

    REFRESH: sel_t.

    READ TABLE gt_msgtab_ext INTO gs_msgtab_ext INDEX line_no.
    IF NOT ( gs_msgtab_ext-queuename IS INITIAL ) .
*          concatenate gs_msgtab_ext-queueint(4) '*' into lv_queue.
      lv_queue = gs_msgtab_ext-queuename.
      IF ( gs_msgtab_ext-adapt_typ = 'IDOC'  AND
           gs_msgtab_ext-qosmode = if_xms_message_xmb=>co_qos_exactly_once_in_order ).
        sel_s-selname = 'QNAME'.
        sel_s-sign    = 'I'.
        sel_s-option  = 'EQ'.
        sel_s-low     =  lv_queue.
        SUBMIT rstrfcm1
          WITH SELECTION-TABLE sel_t
          AND RETURN.                                    "#EC CI_SUBMIT
      ELSEIF gs_msgtab_ext-pid CS if_xms_persist_const=>co_pipeline_pattern_ws.
        IF gs_msgtab_ext-mandt <> sy-mandt.
          MESSAGE i184(xms_adm) WITH gs_msgtab_ext-mandt DISPLAY LIKE 'E'.
        ELSE.
          CALL METHOD cl_soap_sequence_manager=>navigate_queue
            EXPORTING
              sequence_id = gs_msgtab_ext-queueguid
              pipeline_id = gs_msgtab_ext-pid.
        ENDIF.
      ELSEIF gs_msgtab_ext-pid CS if_xms_persist_const=>co_pipeline_pattern_ev.
        IF gs_msgtab_ext-mandt <> sy-mandt.
          MESSAGE i184(xms_adm) WITH gs_msgtab_ext-mandt DISPLAY LIKE 'E'.
        ELSE.
          CALL METHOD cl_event_mon_handling=>navigate_queue_by_msgid
            EXPORTING
              msgid = gs_msgtab_ext-msgguid.
        ENDIF.
      ELSE.
        IF gs_msgtab_ext-eo_refid NE 'BGRFC'.
          SUBMIT rstrfcm3
            WITH client = gs_msgtab_ext-mandt
            WITH qtab  = lv_queue
            AND RETURN.
        ELSE.
          cl_xms_bgrfc_mon=>call( lv_queue ).
        ENDIF.                                           "#EC CI_SUBMIT
      ENDIF.
    ELSE.
      MESSAGE s036(xms_adm) DISPLAY LIKE 'W'.
    ENDIF.

  ENDMETHOD.                    "LCL_APPLICATION

* method invoke_sequence_moni
  METHOD invoke_sequence_moni.
    DATA:            lv_queue          TYPE trfcqnam.
    DATA:
      sel_s TYPE rsparams,                                  "#EC NEEDED
      sel_t TYPE STANDARD TABLE OF rsparams.

    REFRESH: sel_t.

    READ TABLE gt_msgtab_ext INTO gs_msgtab_ext INDEX line_no.
    IF NOT ( gs_msgtab_ext-queueguid IS INITIAL )
       AND gs_msgtab_ext-pid CS if_xms_persist_const=>co_pipeline_pattern_ws.
      IF gs_msgtab_ext-mandt <> sy-mandt.
        MESSAGE i184(xms_adm) WITH gs_msgtab_ext-mandt DISPLAY LIKE 'E'.
      ELSE.
        SUBMIT srt_seq_monitor
                WITH pseqid = gs_msgtab_ext-queueguid AND RETURN.
      ENDIF.
    ELSE.
      MESSAGE s036(xms_adm) DISPLAY LIKE 'W'.
    ENDIF.

  ENDMETHOD.                    "LCL_APPLICATION

* method invoke_mmf_moni
  METHOD invoke_mmf_moni.
    DATA: l_date_low  TYPE sydatum,
          l_date_high TYPE sydatum.
    REFRESH: sel_t.

    READ TABLE gt_msgtab_ext INTO gs_msgtab_ext INDEX line_no.

* invoke mmf monitor only if in right client
    IF gs_msgtab_ext-mandt = sy-mandt.

      IF ( gs_msgtab_ext-gen_entry = 'M' ) .
        l_date_low = gs_msgtab_ext-initdate - 1.
        l_date_high = gs_msgtab_ext-initdate + 1.
        SUBMIT sxms_mmf_monitor
          WITH exedate  EQ l_date_low
          WITH exe2date EQ l_date_high
          WITH pguid = gs_msgtab_ext-msgguid
          AND RETURN.
      ENDIF.
    ELSE.
      MESSAGE s142(xms_adm) DISPLAY LIKE 'I'.
    ENDIF.

  ENDMETHOD.                    "LCL_APPLICATION

* method call sproxy.
  METHOD invoke_sproxy.
    DATA: ls_proxy_key TYPE cl_proxy_public_utils=>t_proxy_key.
    DATA: lx_prx_fault TYPE REF TO cx_proxy_fault.
    DATA: lv_text      TYPE string.

    AUTHORITY-CHECK OBJECT 'S_DEVELOP'
    ID 'DEVCLASS' DUMMY
    ID 'OBJTYPE'  DUMMY
    ID 'OBJNAME'  DUMMY
    ID 'P_GROUP'  DUMMY
    ID 'ACTVT'    FIELD '03'.
    IF sy-subrc <> 0.
      "You are not authorized to execute this object
      MESSAGE s113(xms_moni) DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.

    TRY.
        ls_proxy_key = cl_proxy_public_utils=>get_proxy_key_by_esr_key_sngl(
          type      = 'ifmmessif'
          name      = itf_name
          namespace = itf_ns
        ).
        IF ls_proxy_key-abap_key-obj_name IS INITIAL.
          MESSAGE s191(xms_adm) WITH itf_name INTO lv_text.
          CONCATENATE '"' lv_text '"' INTO lv_text.
          MESSAGE s394(xms_adm) WITH lv_text 'CALL_SPROXY' DISPLAY LIKE 'W'.
          RETURN.
        ENDIF.
        cl_proxy_wb_tool=>show( object = ls_proxy_key-abap_key-object obj_name = ls_proxy_key-abap_key-obj_name ).
      CATCH cx_proxy_parameter_error.                   "#EC NO_HANDLER
        "TYPE, NAME or NAMESPACE is empty...
      CATCH cx_proxy_fault INTO lx_prx_fault.
        MESSAGE s036(xms_adm) DISPLAY LIKE 'E'.
        RETURN.
    ENDTRY.

  ENDMETHOD.

* method invoke_comp_vers
  METHOD invoke_comp_vers.

    DATA: lv_version  TYPE sxmslsqnbr,
          lv_logsqnbr TYPE sxmslsqnbr,
          lv_pipeline TYPE sxmspid.

    REFRESH: sel_t.

    READ TABLE gt_msgtab_ext INTO gs_msgtab_ext INDEX line_no.
    lv_pipeline = gs_msgtab_ext-pid.
* list not expanded for this message
* then display the current message
    IF gs_msgtab_ext-expanded = space.
      CLEAR: lv_logsqnbr.

      TRY.
          CALL METHOD cl_xms_persist_adm=>find_last_version_pub
            EXPORTING
              im_msgguid    = gs_msgtab_ext-msgguid
              im_pid        = gs_msgtab_ext-pid
            IMPORTING
              last_version  = lv_version
              last_logsqnbr = lv_logsqnbr.
        CATCH cx_xms_syserr_persist .                   "#EC NO_HANDLER
      ENDTRY.
* list is expanded
* then display the selected message version
    ELSE.
      lv_logsqnbr = gs_msgtab_ext-version.
    ENDIF.
    SUBMIT rsxmb_display_msg_vers_new
      WITH msgguid  = gs_msgtab_ext-msgguid
      WITH version  = lv_logsqnbr
      WITH pipeline = lv_pipeline
      WITH kind     = msg_compare
      WITH msgmandt = gs_msgtab_ext-mandt
      WITH msgpid   = gs_msgtab_ext-pid
      AND RETURN.                                        "#EC CI_SUBMIT

  ENDMETHOD.                    "LCL_APPLICATION

* method get_error
  METHOD get_error.
    DATA:
         lv_version    TYPE sxmslsqnbr
       , lv_logsqnbr   TYPE sxmslsqnbr
       , lt_index_rows TYPE lvc_t_row
       , lt_row_no     TYPE lvc_t_roid
       , gs_row_no     TYPE lvc_s_roid
       .
* ---
* read the specified row
    CALL METHOD msglist->get_selected_rows
      IMPORTING
        et_index_rows = lt_index_rows
        et_row_no     = lt_row_no.
    IF sy-subrc = 0.
      LOOP AT lt_row_no INTO gs_row_no.
        line_no = gs_row_no-row_id.
        READ TABLE gt_msgtab_ext INTO gs_msgtab_ext INDEX line_no.
        IF sy-subrc = 0.
          IF gs_msgtab_ext-mandt <> sy-mandt. " if message is for a different client, show popup with explanation , instead of "unknown" report
            MESSAGE i185(xms_adm) WITH gs_msgtab_ext-mandt DISPLAY LIKE 'E'.
          ELSE.
* check, if functionality was processed for current message ID (BPM)
            CLEAR gv_msgguid.
            gv_msgguid = gs_msgtab_ext-msgguid.
            READ TABLE gt_processed_msg
              WITH KEY msgguid = gv_msgguid
              TRANSPORTING NO FIELDS.
            IF sy-subrc = 0.
* already executed
              CONTINUE.
            ENDIF.
            IF gs_msgtab_ext-expanded = space.
              CLEAR: lv_logsqnbr.

              TRY.
                  CALL METHOD cl_xms_persist_adm=>find_last_version_pub
                    EXPORTING
                      im_msgguid    = gs_msgtab_ext-msgguid
                      im_pid        = gs_msgtab_ext-pid
                    IMPORTING
                      last_version  = lv_version
                      last_logsqnbr = lv_logsqnbr.
                CATCH cx_xms_syserr_persist .           "#EC NO_HANDLER
              ENDTRY.
            ELSE.
              lv_logsqnbr = gs_msgtab_ext-version.
            ENDIF.
            CALL METHOD display_error
              EXPORTING
                msgguid = gs_msgtab_ext-msgguid
                pid     = gs_msgtab_ext-pid
                client  = gs_msgtab_ext-mandt
                version = lv_logsqnbr.

* remember message ID's for which the functionality was executed (BPM)
            IF NOT gv_msgguid IS INITIAL.
              gs_processed_msg-msgguid = gv_msgguid.
              APPEND gs_processed_msg TO gt_processed_msg.
            ENDIF.
          ENDIF.
        ENDIF.
      ENDLOOP.
* free memory (BPM)
      FREE gt_processed_msg[].
    ENDIF.

  ENDMETHOD.                    "LCL_APPLICATION

* method history
  METHOD history.

    DATA: lt_index_rows TYPE lvc_t_row,
          lt_row_no     TYPE lvc_t_roid,
          gs_row_no     TYPE lvc_s_roid.

* read the specified row
    CALL METHOD msglist->get_selected_rows
      IMPORTING
        et_index_rows = lt_index_rows
        et_row_no     = lt_row_no.
    READ TABLE lt_row_no INDEX 1 TRANSPORTING NO FIELDS.
    IF sy-subrc = 0.
      LOOP AT lt_row_no INTO gs_row_no.
        line_no = gs_row_no-row_id.
        READ TABLE gt_msgtab_ext INTO gs_msgtab_ext INDEX line_no.
* avoid multiple screen calls for the same message (BPM)
        gv_msgguid = gs_msgtab_ext-msgguid.
        READ TABLE gt_processed_msg
          WITH KEY msgguid = gv_msgguid
          TRANSPORTING NO FIELDS.
        IF sy-subrc = 0.
* message already restarted/processed
          CONTINUE.
        ENDIF.
        CALL SCREEN 200 STARTING AT 20 5.
* remember the already restarted/processed messages (BPM)
        gs_processed_msg-msgguid = gv_msgguid.
        APPEND gs_processed_msg TO gt_processed_msg.
      ENDLOOP.
    ELSE.
      MESSAGE s034(xms_adm) DISPLAY LIKE 'E'.
    ENDIF.

* free memory (BPM)
    FREE gt_processed_msg[].
  ENDMETHOD.                    "LCL_APPLICATION

* method restart
  METHOD restart.

    DATA:
      lt_index_rows    TYPE lvc_t_row
    , lt_row_no        TYPE lvc_t_roid
    , gs_row_no        TYPE lvc_s_roid
    , lt_restart_msgs  TYPE sxmsadminmsgt
    , ls_restart_msg   TYPE sxmsadminmsg
    , restart_trace
    , lt_msgstate_attr TYPE sxmsmstat_attr_t
    , ls_msgstate_attr TYPE sxmsmstat_attr
    , lv_answer        TYPE c
    , success
    , lv_allowed
    , lv_validation_error
    , lv_skip_validation
    , ls_result        TYPE sxmsadminresult
    , lt_result        TYPE sxmsadminresulttab
    .
* ---
    CALL FUNCTION 'POPUP_TO_CONFIRM'
      EXPORTING
        titlebar              = TEXT-150
        text_question         = TEXT-151
        text_button_1         = 'beibehalten'(152)
        text_button_2         = 'erhhen'(153)
        default_button        = '1'
        display_cancel_button = 'X'
        start_column          = 25
        start_row             = 6
      IMPORTING
        answer                = lv_answer
      EXCEPTIONS
        text_not_found        = 1
        OTHERS                = 2.
    IF sy-subrc NE 0.
      EXIT.
    ENDIF.

    CASE lv_answer.
      WHEN '2'.
        restart_trace ='X'.
      WHEN 'A'.
        MESSAGE s403(xms_adm).
        EXIT.
    ENDCASE.

* read the specified rows
    CALL METHOD msglist->get_selected_rows
      IMPORTING
        et_index_rows = lt_index_rows
        et_row_no     = lt_row_no.
    IF sy-subrc = 0.
      success = space.
* first check selected messages
      lv_validation_error = space.
      LOOP AT lt_row_no INTO gs_row_no.
        line_no = gs_row_no-row_id.
        CLEAR ls_restart_msg-last_version.
        READ TABLE gt_msgtab_ext INTO gs_msgtab_ext INDEX line_no.
* check restart authorization
        CALL METHOD admin_check
          EXPORTING
            p_action  = 'R'
            p_master  = gs_msgtab_ext
          IMPORTING
            p_allowed = lv_allowed.
        IF lv_allowed IS INITIAL.
          MESSAGE s100(xms_adm) DISPLAY LIKE 'E' WITH 'Keine Berechtigung für diese Message'(147).
          CONTINUE.
        ENDIF.
* avoid multiple restarts of the same message (BPM)
        READ TABLE gt_processed_msg
          WITH KEY msgguid = gs_msgtab_ext-msgguid
          TRANSPORTING NO FIELDS.
        IF sy-subrc = 0.
* message already restarted/processed
          CONTINUE.
        ENDIF.
        ls_restart_msg-msgguid  = gs_msgtab_ext-msgguid.
        ls_restart_msg-pid      = gs_msgtab_ext-pid.
        ls_restart_msg-version  = gs_msgtab_ext-version.
        IF gs_msgtab_ext-expanded IS INITIAL.
          ls_restart_msg-last_version = 'X'.
        ENDIF.
* only restart messages with restartable status
        LOOP AT gt_msgtab_ext INTO gs_msgtab_ext
          WHERE msgguid  = ls_restart_msg-msgguid
          AND   pid      = ls_restart_msg-pid.
        ENDLOOP.
        CALL FUNCTION 'SXMB_GET_STATUS_ATTRIBUTES'
          EXPORTING
            im_langu           = sy-langu
            im_msgstate        = gs_msgtab_ext-msgstate
            im_icon_convert    = space
          IMPORTING
            ex_msgstate_attr   = lt_msgstate_attr
          EXCEPTIONS
            msgstate_not_found = 1
            OTHERS             = 2.
        IF sy-subrc <> 0.
          MESSAGE ID sy-msgid TYPE 'S' NUMBER sy-msgno DISPLAY LIKE 'E'
          WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
* free memory (BPM)
          FREE gt_processed_msg[].
          EXIT.
        ENDIF.
        READ TABLE lt_msgstate_attr INDEX 1 INTO ls_msgstate_attr.
        IF ls_msgstate_attr-restart <> 'X'.
          MESSAGE i085(xms_adm) DISPLAY LIKE 'E' WITH gs_msgtab_ext-msgguid.
          CONTINUE.
        ELSEIF gs_msgtab_ext-msgtype = cl_xms_persist=>co_sync.
          MESSAGE i085(xms_adm) DISPLAY LIKE 'E' WITH gs_msgtab_ext-msgguid.
          CONTINUE.
        ELSEIF gs_msgtab_ext-mandt <> sy-mandt.
          MESSAGE i105(xms_adm) DISPLAY LIKE 'E' WITH gs_msgtab_ext-msgguid gs_msgtab_ext-mandt.
          CONTINUE.
        ENDIF.
* check if there is at least one message in validation error state
        IF gs_msgtab_ext-errcat = cx_xms_syserr_validation=>co_area_xml_validation_inb OR
        gs_msgtab_ext-errcat = cx_xms_syserr_validation=>co_area_xml_validation_out.
          lv_validation_error = 'X'.
        ENDIF.
* add message to list of messages to be restarted
        APPEND ls_restart_msg TO lt_restart_msgs.
* remember the already restarted/processed messages (BPM)
        gs_processed_msg-msgguid = ls_restart_msg-msgguid.
        APPEND gs_processed_msg TO gt_processed_msg.
      ENDLOOP.

* ask, if for messages with validation error, the validation step shall be skipped
      lv_skip_validation = if_xms_main=>co_false.
      IF lv_validation_error = 'X'.
        CALL FUNCTION 'POPUP_TO_CONFIRM'
          EXPORTING
            titlebar              = TEXT-155
            text_question         = TEXT-156
            text_button_1         = 'Ja'(157)
            text_button_2         = 'Nein'(158)
            default_button        = '2'
            display_cancel_button = 'X'
            start_column          = 25
            start_row             = 6
          IMPORTING
            answer                = lv_answer
          EXCEPTIONS
            text_not_found        = 1
            OTHERS                = 2.
        IF sy-subrc NE 0.
* free memory (BPM)
          FREE gt_processed_msg[].
          EXIT.
        ENDIF.
        CASE lv_answer.
          WHEN '1'.
            lv_skip_validation = if_xms_main=>co_true.
          WHEN 'A'.
            MESSAGE s403(xms_adm).
* free memory (BPM)
            FREE gt_processed_msg[].
            EXIT.
        ENDCASE.
      ENDIF.
* restart the messages
      CALL FUNCTION 'SXMB_INVOKE_ADMIN_ACTION_INT'
        EXPORTING
          im_msgs            = lt_restart_msgs
          im_action          = 'R'
          im_skip_validation = lv_skip_validation
          im_restart_trace   = restart_trace
        IMPORTING
          ex_admin_result    = lt_result.
      LOOP AT lt_result INTO ls_result.
        IF ls_result-was_successful = if_xms_main=>co_true.
          success = 'X'.
        ELSE.
          MESSAGE ls_result-text TYPE 'I' DISPLAY LIKE 'E'.
        ENDIF.
      ENDLOOP.
      IF success = 'X'.
        MESSAGE s100(xms_adm) WITH TEXT-025.
      ENDIF.
    ENDIF.

* free memory (BPM)
    FREE gt_processed_msg[].
  ENDMETHOD.                    "LCL_APPLICATION

* method accept
  METHOD accept.

    DATA:
       lt_index_rows    TYPE lvc_t_row
     , lt_row_no        TYPE lvc_t_roid
     , gs_row_no        TYPE lvc_s_roid
     , lt_accept_msgs   TYPE sxmsadminmsgt
     , ls_accept_msg    TYPE sxmsadminmsg
     , lt_msgstate_attr TYPE sxmsmstat_attr_t
     , ls_msgstate_attr TYPE sxmsmstat_attr
     , lv_answer        TYPE c
     , lv_allowed
     , success
     , ls_result        TYPE sxmsadminresult
     , lt_result        TYPE sxmsadminresulttab
     .
* ---
    CALL FUNCTION 'POPUP_TO_CONFIRM'
      EXPORTING
        titlebar      = TEXT-110
        text_question = TEXT-109
      IMPORTING
        answer        = lv_answer
      EXCEPTIONS
        OTHERS        = 0.
    IF lv_answer <> '1'.
      MESSAGE s403(xms_adm).
      EXIT.
    ENDIF.
* read the specified row
    CALL METHOD msglist->get_selected_rows
      IMPORTING
        et_index_rows = lt_index_rows
        et_row_no     = lt_row_no.
    IF sy-subrc = 0.
      success = space.
      LOOP AT lt_row_no INTO gs_row_no.
        line_no = gs_row_no-row_id.
        READ TABLE gt_msgtab_ext INTO gs_msgtab_ext INDEX line_no.
* check cancel authorization
        CALL METHOD admin_check
          EXPORTING
            p_action  = 'C'
            p_master  = gs_msgtab_ext
          IMPORTING
            p_allowed = lv_allowed.
        IF lv_allowed IS INITIAL.
          MESSAGE s100(xms_adm) DISPLAY LIKE 'E' WITH 'Keine Berechtigung fr diese Message'(147).
          CONTINUE.
        ENDIF.
* avoid multiple restarts of the same message (BPM)
        READ TABLE gt_processed_msg
          WITH KEY msgguid = gs_msgtab_ext-msgguid
          TRANSPORTING NO FIELDS.
        IF sy-subrc = 0.
* message already finished/processed
          CONTINUE.
        ENDIF.
        ls_accept_msg-msgguid  = gs_msgtab_ext-msgguid.
        ls_accept_msg-pid      = gs_msgtab_ext-pid.
* only cancel messages with cancelable status
        LOOP AT gt_msgtab_ext INTO gs_msgtab_ext
          WHERE msgguid  = ls_accept_msg-msgguid
          AND   pid      = ls_accept_msg-pid.
        ENDLOOP.
        CALL FUNCTION 'SXMB_GET_STATUS_ATTRIBUTES'
          EXPORTING
            im_langu           = sy-langu
            im_msgstate        = gs_msgtab_ext-msgstate
            im_icon_convert    = space
          IMPORTING
            ex_msgstate_attr   = lt_msgstate_attr
          EXCEPTIONS
            msgstate_not_found = 1
            OTHERS             = 2.
        IF sy-subrc <> 0.
          MESSAGE ID sy-msgid TYPE 'I' NUMBER sy-msgno DISPLAY LIKE 'E'
          WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
* free memory (BPM)
          FREE gt_processed_msg[].
          EXIT.
        ENDIF.
        READ TABLE lt_msgstate_attr INDEX 1 INTO ls_msgstate_attr.
        IF ls_msgstate_attr-cancel <> 'X'.
          MESSAGE i108(xms_adm)  DISPLAY LIKE 'E' WITH gs_msgtab_ext-msgguid.
          CONTINUE.
        ELSEIF gs_msgtab_ext-msgtype = cl_xms_persist=>co_sync.
          MESSAGE i108(xms_adm) DISPLAY LIKE 'E' WITH gs_msgtab_ext-msgguid.
          CONTINUE.
        ELSEIF gs_msgtab_ext-mandt <> sy-mandt.
          MESSAGE i109(xms_adm)  DISPLAY LIKE 'E' WITH gs_msgtab_ext-msgguid gs_msgtab_ext-mandt.
          CONTINUE.
        ELSE.
* add message to list of messages to be restarted
          APPEND ls_accept_msg TO lt_accept_msgs.
* remember the already restarted/processed messages (BPM)
          gs_processed_msg-msgguid = ls_accept_msg-msgguid.
          APPEND gs_processed_msg TO gt_processed_msg.
        ENDIF.
      ENDLOOP.
* cancel the messages
      CALL FUNCTION 'SXMB_INVOKE_ADMIN_ACTION_INT'
        EXPORTING
          im_msgs         = lt_accept_msgs
          im_action       = 'C'
        IMPORTING
          ex_admin_result = lt_result.
      LOOP AT lt_result INTO ls_result.
        IF ls_result-was_successful = if_xms_main=>co_true.
          success = 'X'.
        ELSE.
          MESSAGE ls_result-text TYPE 'I' DISPLAY LIKE 'E'.
        ENDIF.
      ENDLOOP.

      IF success = 'X'.
        MESSAGE s100(xms_adm) WITH TEXT-060.
      ENDIF.
    ENDIF.
    FREE gt_processed_msg[].

  ENDMETHOD.                    "LCL_APPLICATION

* method terminate
  METHOD terminate.

    DATA: lt_index_rows TYPE lvc_t_row,
          lt_row_no     TYPE lvc_t_roid,
          gs_row_no     TYPE lvc_s_roid.
    DATA: lt_terminate_msgs  TYPE sxmsadminmsgt.
    DATA: ls_terminate_msg  TYPE sxmsadminmsg.
    DATA: lt_msgstate_attr TYPE sxmsmstat_attr_t,
          ls_msgstate_attr TYPE sxmsmstat_attr.
    DATA: lv_answer  TYPE c,
          lv_allowed,
          success,
          ls_result  TYPE sxmsadminresult,
          lt_result  TYPE sxmsadminresulttab.

    CALL FUNCTION 'POPUP_TO_CONFIRM'
      EXPORTING
        titlebar      = TEXT-110
        text_question = TEXT-160
      IMPORTING
        answer        = lv_answer
      EXCEPTIONS
        OTHERS        = 0.
    IF lv_answer <> '1'.
      MESSAGE s403(xms_adm).
      EXIT.
    ENDIF.
* read the specified row
    CALL METHOD msglist->get_selected_rows
      IMPORTING
        et_index_rows = lt_index_rows
        et_row_no     = lt_row_no.

    IF sy-subrc = 0.
      success = space.
      LOOP AT lt_row_no INTO gs_row_no.
        line_no = gs_row_no-row_id.

        READ TABLE gt_msgtab_ext INTO gs_msgtab_ext INDEX line_no.

* check terminate authorization (use the same as for cancel)
        CALL METHOD admin_check
          EXPORTING
            p_action  = 'C'
            p_master  = gs_msgtab_ext
          IMPORTING
            p_allowed = lv_allowed.
        IF lv_allowed IS INITIAL.
          MESSAGE s100(xms_adm) DISPLAY LIKE 'E' WITH 'Keine Berechtigung fr diese Message'(147).
          CONTINUE.
        ENDIF.


        ls_terminate_msg-msgguid  = gs_msgtab_ext-msgguid.
        ls_terminate_msg-pid      = gs_msgtab_ext-pid.

        LOOP AT gt_msgtab_ext INTO gs_msgtab_ext
          WHERE msgguid  = ls_terminate_msg-msgguid
          AND   pid      = ls_terminate_msg-pid.
        ENDLOOP.
        IF gs_msgtab_ext-pid CS if_xms_persist_const=>co_pipeline_pattern_ws.
* terminate sequence only for WS message
* add message to list of messages to be terminated
          APPEND ls_terminate_msg TO lt_terminate_msgs.

        ELSE.
          MESSAGE i118(xms_adm) DISPLAY LIKE 'E'.

        ENDIF.
      ENDLOOP.

* terminate the messages
      CALL FUNCTION 'SXMB_INVOKE_ADMIN_ACTION_INT'
        EXPORTING
          im_msgs         = lt_terminate_msgs
          im_action       = 'T'
        IMPORTING
          ex_admin_result = lt_result.
      LOOP AT lt_result INTO ls_result.
        IF ls_result-was_successful = if_xms_main=>co_true.
          success = 'X'.
        ELSE.
          MESSAGE i100(xms_adm) DISPLAY LIKE 'E' WITH ls_result-text.
        ENDIF.
      ENDLOOP.


      IF success = 'X'.
        MESSAGE s100(xms_adm) WITH TEXT-060.
      ENDIF.
    ENDIF.
  ENDMETHOD.                    "LCL_APPLICATION

* method get_all_rows
  METHOD get_all_rows.

* first delete existing versions
    DELETE gt_msgtab_ext
      WHERE version <> 0.

    init_vers = 'X'.

* read each row
    LOOP AT gt_msgtab_ext INTO gs_msgtab_ext.
      IF gs_msgtab_ext-version IS INITIAL.
        line_no = sy-tabix.
        gs_msgtab_ext-expanded = 'X'.

        MODIFY gt_msgtab_ext FROM gs_msgtab_ext.
      ENDIF.
    ENDLOOP.
    CALL METHOD display_version.

  ENDMETHOD.                    "LCL_APPLICATION

* method no_vers
  METHOD no_vers.
    DATA ls_msgtab     LIKE LINE OF gt_msgtab.

* first delete existing versions
    DELETE gt_msgtab_ext
      WHERE expanded = 'X'.

    init_vers = ' '.

* read each final version of expanded messages
    LOOP AT gt_msgtab_ext INTO gs_msgtab_ext WHERE expanded = 'L'.
      gs_msgtab_ext-version  = '000'.
      gs_msgtab_ext-expanded = ''.
      gs_msgtab_ext-pelname    = TEXT-042.
*     restore message state of current version
      READ TABLE gt_msgtab INTO ls_msgtab
        WITH KEY msgguid  = gs_msgtab_ext-msgguid
                 pid      = gs_msgtab_ext-pid
                 BINARY SEARCH.
      IF sy-subrc = 0.
        gs_msgtab_ext-msgstate = ls_msgtab-msgstate.
        CALL METHOD display_status_single
          CHANGING
            msgtab = gs_msgtab_ext.
      ENDIF.
      MODIFY gt_msgtab_ext FROM gs_msgtab_ext.
    ENDLOOP.
    CALL METHOD display_version.

  ENDMETHOD.                    "LCL_APPLICATION

* method get_version
  METHOD get_version.

*    DATA: dummy_date TYPE sy-datum.

    DELETE gt_msgtab_ext
      WHERE msgguid =  gs_msgtab_ext-msgguid
      AND   pid     =  gs_msgtab_ext-pid
      AND   version <> 0.

    REFRESH: gt_verstab.

    TRY.
        CALL METHOD persist->read_all_msg_vers_pub
          EXPORTING
            im_msgguid = gs_msgtab_ext-msgguid
            im_pid     = gs_msgtab_ext-pid
          IMPORTING
            ex_verstab = gt_verstab.

      CATCH cx_xms_syserr_persist INTO oref.
        IF ok_code <> 'ALLVERS'.
          text = oref->get_text( ).
          MESSAGE s100(xms_adm)
            DISPLAY LIKE 'E' WITH text.
        ENDIF.
    ENDTRY.

    SORT gt_verstab BY version.
    READ TABLE gt_msgtab_ext INTO gs_msgtab_ext
      INDEX line_no.

    LOOP AT gt_verstab INTO gs_verstab.
      IF gs_verstab-version > 0.
        line_no = line_no + 1.
      ENDIF.
      gs_msgtab_ext-version   = gs_verstab-version.
      gs_msgtab_ext-rest_vers = gs_verstab-rest_vers.

* get pipeline element name
      CLEAR gs_msgtab_ext-pelname.
      READ TABLE gt_plelt INTO gs_plelt
        WITH KEY pipeelguid = gs_verstab-pelguid.
      IF sy-subrc = 0.
        gs_msgtab_ext-pelname = gs_plelt-txt.
      ENDIF.
* message version
      IF gs_msgtab_ext-version <> 0.
* no pipeline element name found => find a nice name
        IF gs_msgtab_ext-pelname = space.
* is it a response ?
          IF gs_verstab-msgstate
             = cl_xms_persist=>co_stat_processed    OR
             gs_verstab-msgstate
             = cl_xms_persist=>co_stat_archivable   OR
             gs_verstab-msgstate
             = cl_xms_persist=>co_stat_deletable    OR
             gs_verstab-msgstate
             = cl_xms_persist=>co_stat_error        OR
             gs_verstab-msgstate
             = cl_xms_persist=>co_stat_error_send   OR
             gs_verstab-msgstate
             = cl_xms_persist=>co_stat_error_pipe   OR
             gs_verstab-msgstate
             = cl_xms_persist=>co_stat_error_appl   OR
             gs_verstab-msgstate
             = cl_xms_persist=>co_stat_retry_end.
            gs_msgtab_ext-pelname = TEXT-019.
* no it's a begin message
          ELSE.
            gs_msgtab_ext-pelname = TEXT-007.
          ENDIF.
        ENDIF.
* version 0 is always a begin message
      ELSE.
        gs_msgtab_ext-pelname = TEXT-007.
      ENDIF.
* no name was found => then believe it's a begin message
      IF gs_msgtab_ext-pelname = space.
        gs_msgtab_ext-pelname = TEXT-007.
      ENDIF.
* special name for splitter
      IF gs_verstab-msgstate
          = cl_xms_persist=>co_stat_in_to_out    OR
          gs_verstab-msgstate
          = cl_xms_persist=>co_stat_splitted_end OR
          gs_verstab-msgstate
          = cl_xms_persist=>co_stat_splitted_cont.
        gs_msgtab_ext-pelname    = TEXT-030.
      ENDIF.
*  special name for restart
      IF gs_verstab-msgstate =
           cl_xms_persist=>co_stat_error_confirmed.
        gs_msgtab_ext-pelname = TEXT-113.
      ENDIF.

      IF NOT ( gs_verstab-pid IS INITIAL ) .
        gs_msgtab_ext-pid = gs_verstab-pid.
      ENDIF.

      gs_msgtab_ext-msgstate = gs_verstab-msgstate.

      IF NOT ( gs_verstab-client IS INITIAL ) .
        gs_msgtab_ext-client = gs_verstab-client.
      ENDIF.

      CONVERT TIME STAMP gs_verstab-timestamp TIME ZONE sy-zonlo
        INTO DATE gs_msgtab_ext-exedate TIME gs_msgtab_ext-exetime.

      IF gs_verstab-log_entry  = '1'.
        gs_msgtab_ext-log_icon = icon_okay.
        gs_msgtab_ext-staticon = icon_space.
        CLEAR: gs_msgtab_ext-msgstate.
      ELSE.
        gs_msgtab_ext-log_icon = icon_space.
      ENDIF.

*     set status info for version entry
      CALL METHOD display_status_single
        CHANGING
          msgtab = gs_msgtab_ext.

      IF gs_verstab-version > 0.
        INSERT gs_msgtab_ext INTO gt_msgtab_ext INDEX line_no.
      ELSE.
        gs_msgtab_ext-expanded = 'X'.
        MODIFY gt_msgtab_ext FROM gs_msgtab_ext INDEX line_no.
      ENDIF.
    ENDLOOP.
    gs_msgtab_ext-expanded = 'L'.     " last version entry
    MODIFY gt_msgtab_ext INDEX line_no FROM gs_msgtab_ext
      TRANSPORTING expanded.

    init_vers = 'X'.

  ENDMETHOD.                    "LCL_APPLICATION

* method check_list2
  METHOD check_list2.
    DATA:
        lt_row_no         TYPE lvc_t_roid
      , ls_row_no         TYPE lvc_s_roid
      , ls_msgtab_ext     LIKE LINE OF gt_msgtab_ext
      , lt_message_handle TYPE sxms_message_handles
      , lt_message_handle_queue TYPE sxms_message_handles
      , ls_message_handle TYPE LINE OF sxms_message_handles
      , lv_lines          TYPE sytabix
      .
* ---
*---get marked messages of grid
    IF all_entries = '0' OR
       all_entries = 'X'.
      CALL METHOD msglist->get_selected_rows
        IMPORTING
          et_row_no = lt_row_no.
      DESCRIBE TABLE lt_row_no LINES lv_lines.
      IF lv_lines = 0.
        MESSAGE s405(xms_adm).
        EXIT.
      ENDIF.
*---get corresponding messages
      LOOP AT lt_row_no INTO ls_row_no.
        READ TABLE gt_msgtab_ext
          INTO ls_msgtab_ext
          INDEX ls_row_no-row_id.
        IF ls_msgtab_ext-msgstate = if_xms_persist=>co_stat_processed.
          IF ls_msgtab_ext-adapt_stat <> if_xms_persist=>co_stat_adap_processed.
*-----items for status refresh of outbound adapter
            ls_message_handle-msgid = ls_msgtab_ext-msgguid.
            ls_message_handle-pid = ls_msgtab_ext-pid.
            ls_message_handle-client = ls_msgtab_ext-mandt.
            ls_message_handle-adapterid = ls_msgtab_ext-adapt_typ.
            ls_message_handle-handle = ls_msgtab_ext-eo_refvl_o.
            ls_message_handle-handletype = ls_msgtab_ext-eo_refid_o.
            ls_message_handle-status = ls_msgtab_ext-adapt_stat.
            ls_message_handle-ack_state = ls_msgtab_ext-ack_state.
            INSERT ls_message_handle INTO TABLE lt_message_handle.
          ENDIF.
        ELSE.
*-----items for status refresh of outbound queue
          ls_message_handle-msgid = ls_msgtab_ext-msgguid.
          ls_message_handle-pid = ls_msgtab_ext-pid.
          ls_message_handle-client = ls_msgtab_ext-mandt.
          ls_message_handle-adapterid = space.
          ls_message_handle-handle = ls_msgtab_ext-eo_refval.
          ls_message_handle-handletype = ls_msgtab_ext-eo_refid.
          ls_message_handle-status = space.
          ls_message_handle-ack_state = ls_msgtab_ext-ack_state.
          INSERT ls_message_handle INTO TABLE lt_message_handle_queue.
        ENDIF.
      ENDLOOP.
    ELSE.
      LOOP AT gt_msgtab_ext INTO ls_msgtab_ext.
        IF ls_msgtab_ext-msgstate = if_xms_persist=>co_stat_processed.
          IF ls_msgtab_ext-adapt_stat <> if_xms_persist=>co_stat_adap_processed.
*-----items for status refresh of outbound adapter
            ls_message_handle-msgid = ls_msgtab_ext-msgguid.
            ls_message_handle-pid = ls_msgtab_ext-pid.
            ls_message_handle-client = ls_msgtab_ext-mandt.
            ls_message_handle-adapterid = ls_msgtab_ext-adapt_typ.
            ls_message_handle-handle = ls_msgtab_ext-eo_refvl_o.
            ls_message_handle-handletype = ls_msgtab_ext-eo_refid_o.
            ls_message_handle-status = ls_msgtab_ext-adapt_stat.
            ls_message_handle-ack_state = ls_msgtab_ext-ack_state.
            INSERT ls_message_handle INTO TABLE lt_message_handle.
          ENDIF.
        ELSE.
*-----items for status refresh of outbound queue
          ls_message_handle-msgid = ls_msgtab_ext-msgguid.
          ls_message_handle-pid = ls_msgtab_ext-pid.
          ls_message_handle-client = ls_msgtab_ext-mandt.
          ls_message_handle-adapterid = space.
          ls_message_handle-handle = ls_msgtab_ext-eo_refval.
          ls_message_handle-handletype = ls_msgtab_ext-eo_refid.
          ls_message_handle-status = space.
          ls_message_handle-ack_state = ls_msgtab_ext-ack_state.
          INSERT ls_message_handle INTO TABLE lt_message_handle_queue.
        ENDIF.
      ENDLOOP.
    ENDIF.
*---get status of outbound adapter
    CALL METHOD cl_xms_adapter=>refresh_adapter_status
      EXPORTING
        im_update_database = '1'
        im_db_commit       = '1'
      CHANGING
        ch_message_handles = lt_message_handle.

*---get status of outbound queue
    CALL METHOD cl_xms_adapter=>get_qrfc_status
      CHANGING
        ch_message_handles = lt_message_handle_queue.
    IF all_entries = '0' OR
       all_entries = 'X'.
*---set status in message list
      LOOP AT lt_row_no INTO ls_row_no.
        READ TABLE gt_msgtab_ext
          INTO ls_msgtab_ext
          INDEX ls_row_no-row_id.
*-----set status of outbound adapter
        READ TABLE lt_message_handle INTO ls_message_handle
          WITH TABLE KEY msgid = ls_msgtab_ext-msgguid
                         pid = ls_msgtab_ext-pid.
        IF sy-subrc = 0.
          ls_msgtab_ext-adapt_stat = ls_message_handle-status.
          MODIFY gt_msgtab_ext FROM ls_msgtab_ext INDEX ls_row_no-row_id.
        ENDIF.
*-----set status of outbound queue
        READ TABLE lt_message_handle_queue INTO ls_message_handle
          WITH TABLE KEY msgid = ls_msgtab_ext-msgguid
                         pid = ls_msgtab_ext-pid.
        IF sy-subrc = 0.
          ls_msgtab_ext-queuestate = ls_message_handle-status.
          MODIFY gt_msgtab_ext FROM ls_msgtab_ext INDEX ls_row_no-row_id.
        ENDIF.
      ENDLOOP.

      display_status( ).
    ELSE.
      LOOP AT gt_msgtab_ext INTO ls_msgtab_ext.
*-----set status of outbound adapter
        READ TABLE lt_message_handle INTO ls_message_handle
          WITH TABLE KEY msgid = ls_msgtab_ext-msgguid
                         pid = ls_msgtab_ext-pid.
        IF sy-subrc = 0.
          ls_msgtab_ext-adapt_stat = ls_message_handle-status.
*          MODIFY gt_msgtab_ext FROM ls_msgtab_ext.
        ENDIF.
*-----set status of outbound queue
        READ TABLE lt_message_handle_queue INTO ls_message_handle
          WITH TABLE KEY msgid = ls_msgtab_ext-msgguid
                         pid = ls_msgtab_ext-pid.
        IF sy-subrc = 0.
          ls_msgtab_ext-queuestate = ls_message_handle-status.
*          MODIFY gt_msgtab_ext FROM ls_msgtab_ext.
        ENDIF.
        CALL METHOD display_status_single
          CHANGING
            msgtab = ls_msgtab_ext.
        MODIFY gt_msgtab_ext FROM ls_msgtab_ext.
      ENDLOOP.
    ENDIF.

  ENDMETHOD.                    "LCL_APPLICATION


* method check_list
  METHOD check_list.
    DATA ls_msgtab     LIKE LINE OF gt_msgtab.

    DATA: check_active.

    REFRESH: gt_eoref_int, gt_eoref_out.
    CLEAR: gs_eoref_int, gs_eoref_out, check_active.

* search all asynchronous messages which still have not finished
* to check for state
    LOOP AT gt_msgtab INTO ls_msgtab
      WHERE msgtype  =  'A'
      AND ( msgstate =  cl_xms_persist=>co_stat_recorded
      OR    msgstate =  cl_xms_persist=>co_stat_processing
      OR    msgstate =  cl_xms_persist=>co_stat_recorded_map
      OR    msgstate =  cl_xms_persist=>co_stat_in_to_out
      OR    msgstate =  cl_xms_persist=>co_stat_error
      OR    msgstate =  cl_xms_persist=>co_stat_error_pipe
      OR    msgstate =  cl_xms_persist=>co_stat_error_send
      OR    msgstate =  cl_xms_persist=>co_stat_error_appl
      OR    msgstate =  cl_xms_persist=>co_stat_retry
      OR    msgstate =  cl_xms_persist=>co_stat_reexec )
      AND   eo_refid <> space.
      MOVE-CORRESPONDING ls_msgtab TO gs_eoref_int.
      APPEND gs_eoref_int TO gt_eoref_int.
    ENDLOOP.
* search all asynchronous messages which have finished
* but have no adapter state (for IDOC or RFC on the outbound side)
* may be we have more outbound adapters in future
* then append additional adapters here
    LOOP AT gt_msgtab INTO ls_msgtab
      WHERE msgtype    =  'A'
      AND ( msgstate   =  cl_xms_persist=>co_stat_processed
      OR    msgstate   =  cl_xms_persist=>co_stat_archivable
      OR    msgstate   =  cl_xms_persist=>co_stat_deletable )
      AND ( adapt_typ  =  'IDOC'
      OR    adapt_typ  =  'RFC' )
      AND ( adapt_stat IS INITIAL
      OR    adapt_stat =  cl_xms_persist=>co_stat_adap_recorded ) .
      MOVE-CORRESPONDING ls_msgtab TO gs_eoref_out.
      APPEND gs_eoref_out TO gt_eoref_out.
    ENDLOOP.

    READ TABLE gt_eoref_int INDEX 1
      TRANSPORTING NO FIELDS.
    IF sy-subrc = 0.
      check_active = 'X'.
    ENDIF.
    READ TABLE gt_eoref_out INDEX 1
      TRANSPORTING NO FIELDS.
    IF sy-subrc = 0.
      check_active = 'X'.
    ENDIF.
    IF check_active = 'X'.
      MESSAGE i100(xms_adm) WITH TEXT-i30.
      CALL FUNCTION 'SXMS_UPDATE_MSG_MONI_STATUS'
        CHANGING
          queue_messages   = gt_eoref_int
          adapter_messages = gt_eoref_out.
* check status
* update master table
      SORT gt_eoref_int.
      REFRESH: gt_adapter.
      LOOP AT gt_eoref_out INTO gs_eoref_out.
        IF NOT ( gs_eoref_out-adapt_stat IS INITIAL ) AND
           NOT ( gs_eoref_out-adapt_stat =
                 cl_xms_persist=>co_stat_adap_recorded ) .
          gs_adapter-msgguid    = gs_eoref_out-msgguid.
          gs_adapter-pid        = gs_eoref_out-pid.
          gs_adapter-adapt_typ  = gs_eoref_out-adapt_typ.
          gs_adapter-adapt_stat = gs_eoref_out-adapt_stat.
          gs_adapter-eo_refid   = gs_eoref_out-eo_refid_o.
          gs_adapter-eo_refval  = gs_eoref_out-eo_refvl_o.
          APPEND gs_adapter TO gt_adapter.
        ENDIF.
      ENDLOOP.
      TRY.
          CALL METHOD cl_xms_persist=>set_adapter_info
            EXPORTING
              im_adapter = gt_adapter.
        CATCH cx_xms_syserr_persist .                   "#EC NO_HANDLER
      ENDTRY.

      MESSAGE s100(xms_adm) WITH TEXT-i32.
    ELSE.
      MESSAGE s100(xms_adm) WITH TEXT-i31.
    ENDIF.

  ENDMETHOD.                    "LCL_APPLICATION

* method display_version
  METHOD display_version.

    CALL METHOD display_list.
    CALL METHOD refresh.

  ENDMETHOD.                    "LCL_APPLICATION

* method get_scroll_info
  METHOD get_scroll_info.

    CALL METHOD msglist->get_scroll_info_via_id
      IMPORTING
        es_row_no   = gs_row_no
        es_row_info = gs_row_info
        es_col_info = gs_col_info.

  ENDMETHOD.                    "LCL_APPLICATION

* method set_scroll_info
  METHOD set_scroll_info.

    CALL METHOD msglist->set_scroll_info_via_id
      EXPORTING
        is_row_no   = gs_row_no
        is_row_info = gs_row_info
        is_col_info = gs_col_info.

  ENDMETHOD.                    "LCL_APPLICATION

* method show legend
  METHOD show_legend.

    CALL FUNCTION 'SXMB_SHOW_ICON_LEGEND'.

*   CALL SCREEN 800 STARTING AT 10 5 ENDING AT 90 25.

  ENDMETHOD.                    "show_legend


* method on_double_click
  METHOD on_double_click.
* handle double click on a specified row
    READ TABLE gt_msgtab_ext INDEX e_row-index
      INTO gs_msgtab_ext.
    IF sy-subrc = 0.
* display message
      IF gs_msgtab_ext-message_id = '00000000000000000000000000000000'.
        MESSAGE s029(xms_adm) DISPLAY LIKE 'E'.
        EXIT.
      ENDIF.
      CALL METHOD invoke_comp_vers
        EXPORTING
          line_no = es_row_no-row_id.
    ENDIF.

  ENDMETHOD.                    "LCL_APPLICATION

* method on_after_user_command
  METHOD on_after_user_command.
*   IMPORTING E_UCOMM E_SAVED E_NOT_PROCESSED,
    DATA: lt_filtered_entries TYPE lvc_t_fidx.

    CASE e_ucomm.
      WHEN cl_gui_alv_grid=>mc_fc_sort.
        CALL METHOD display_list
          EXPORTING
            no_grid_refresh = 'X'.
      WHEN cl_gui_alv_grid=>mc_fc_sort_asc.
        CALL METHOD display_list
          EXPORTING
            no_grid_refresh = 'X'.
      WHEN cl_gui_alv_grid=>mc_fc_sort_dsc.
        CALL METHOD display_list
          EXPORTING
            no_grid_refresh = 'X'.
      WHEN cl_gui_alv_grid=>mc_fc_delete_filter.
        CALL METHOD display_list
          EXPORTING
            no_grid_refresh = 'X'.
        CALL METHOD display_text.
      WHEN cl_gui_alv_grid=>mc_fc_filter.
        CALL METHOD msglist->get_filtered_entries
          IMPORTING
            et_filtered_entries = lt_filtered_entries.
        CALL METHOD display_list
          EXPORTING
            filtered_entries = lt_filtered_entries
            no_grid_refresh  = 'X'.
        CALL METHOD display_text.
      WHEN cl_gui_alv_grid=>mc_mb_filter.
        CALL METHOD msglist->get_filtered_entries
          IMPORTING
            et_filtered_entries = lt_filtered_entries.
        CALL METHOD display_list
          EXPORTING
            filtered_entries = lt_filtered_entries
            no_grid_refresh  = 'X'.
        CALL METHOD display_text.
      WHEN cl_gui_alv_grid=>mc_fc_load_variant.
        CALL METHOD msglist->refresh_table_display.
        CALL METHOD msglist->get_filtered_entries
          IMPORTING
            et_filtered_entries = lt_filtered_entries.
        CALL METHOD display_list
          EXPORTING
            filtered_entries = lt_filtered_entries
            no_grid_refresh  = 'X'.
        CALL METHOD display_text.
      WHEN cl_gui_alv_grid=>mc_fc_current_variant.
        CALL METHOD msglist->refresh_table_display.
        CALL METHOD msglist->get_filtered_entries
          IMPORTING
            et_filtered_entries = lt_filtered_entries.
        CALL METHOD display_list
          EXPORTING
            filtered_entries = lt_filtered_entries
            no_grid_refresh  = 'X'.
        CALL METHOD display_text.
    ENDCASE.

    FREE lt_filtered_entries.
  ENDMETHOD.                    "LCL_APPLICATION

* method on_hotspot_click
  METHOD on_hotspot_click.

    DATA: lv_version  TYPE sxmslsqnbr,
          lv_logsqnbr TYPE sxmslsqnbr.

* handle hotspot click on a specified row
    READ TABLE gt_msgtab_ext INDEX e_row_id-index
      INTO gs_msgtab_ext.
    IF sy-subrc = 0.
* display message
      IF e_column_id = 'MESSAGE_ID' OR e_column_id = 'PERSIST_ID'.
        IF gs_msgtab_ext-msgguid IS INITIAL.
          MESSAGE s029(xms_adm) DISPLAY LIKE 'E'.
          EXIT.
        ENDIF.
        CALL METHOD invoke_comp_vers
          EXPORTING
            line_no = es_row_no-row_id.

* display father message
      ELSEIF e_column_id               =  'PARENTMSG' AND
         NOT ( gs_msgtab_ext-parentmsg IS INITIAL ) .
        CLEAR: lv_logsqnbr.
        TRY.
            CALL METHOD cl_xms_persist_adm=>find_last_version_pub
              EXPORTING
                im_msgguid    = gs_msgtab_ext-msgguid
                im_pid        = gs_msgtab_ext-pid
              IMPORTING
                last_version  = lv_version
                last_logsqnbr = lv_logsqnbr.
          CATCH cx_xms_syserr_persist .                 "#EC NO_HANDLER
        ENDTRY.

* note 740140 begin Display message versions and tree of messages
*        SUBMIT rsxmb_display_msg_with_vers
        SUBMIT rsxmb_display_msg_vers_new
* note 740140 end
              WITH msgguid  = gs_msgtab_ext-parentmsg
*          with version  = lv_logsqnbr
              WITH kind     = msg_compare
              WITH father   = 'X'
              WITH msgmandt    = gs_msgtab_ext-mandt
              WITH msgpid    = gs_msgtab_ext-pid
              AND RETURN.                                "#EC CI_SUBMIT
* display original request message
      ELSEIF e_column_id               =  'REF_TO_MSG' AND
         NOT ( gs_msgtab_ext-ref_to_msg IS INITIAL ) .
        CLEAR: lv_logsqnbr.
        TRY.
            CALL METHOD cl_xms_persist_adm=>find_last_version_pub
              EXPORTING
                im_msgguid    = gs_msgtab_ext-msgguid
                im_pid        = gs_msgtab_ext-pid
              IMPORTING
                last_version  = lv_version
                last_logsqnbr = lv_logsqnbr.
          CATCH cx_xms_syserr_persist .                 "#EC NO_HANDLER
        ENDTRY.

* note 740140 begin Display message versions and tree of messages
*        SUBMIT rsxmb_display_msg_with_vers
        SUBMIT rsxmb_display_msg_vers_new
* note 740140 end
              WITH msgguid  = gs_msgtab_ext-ref_to_msg
*          with version  = lv_logsqnbr
              WITH kind     = msg_compare
              WITH father   = 'X'
              WITH msgmandt = gs_msgtab_ext-mandt
              WITH msgpid   = gs_msgtab_ext-pid
              AND RETURN.                                "#EC CI_SUBMIT

* display request message
      ELSEIF e_column_id               =  'REF_TO_REC_MSG' AND
         NOT ( gs_msgtab_ext-ref_to_rec_msg IS INITIAL ) .

        CLEAR: lv_logsqnbr.

        TRY.
            CALL METHOD cl_xms_persist_adm=>find_last_version_pub
              EXPORTING
                im_msgguid    = gs_msgtab_ext-msgguid
                im_pid        = gs_msgtab_ext-pid
              IMPORTING
                last_version  = lv_version
                last_logsqnbr = lv_logsqnbr.
          CATCH cx_xms_syserr_persist .                 "#EC NO_HANDLER
        ENDTRY.

* note 740140 begin Display message versions and tree of messages
*        SUBMIT rsxmb_display_msg_with_vers
        SUBMIT rsxmb_display_msg_vers_new
* note 740140 end
          WITH msgguid  = gs_msgtab_ext-ref_to_rec_msg
*          with version  = lv_logsqnbr
          WITH kind     = msg_compare
          WITH father   = 'X'
          WITH msgmandt = gs_msgtab_ext-mandt
          WITH msgpid   = gs_msgtab_ext-pid
          AND RETURN.                                    "#EC CI_SUBMIT
* display detail information (date and time)
      ELSEIF e_column_id = 'EXETIME'.
        READ TABLE gt_msgtab_ext INDEX e_row_id-index
          INTO gs_msgtab_ext.
        CALL SCREEN 200 STARTING AT 20 5.
* display internal queue => go to the qRFC Monitor
      ELSEIF e_column_id              =  'QUEUENAME' AND
         NOT ( gs_msgtab_ext-queueint IS INITIAL ) .

        CALL METHOD invoke_queue_moni
          EXPORTING
            line_no = es_row_no-row_id.
* display internal queue => go to the qRFC Monitor
      ELSEIF e_column_id              =  'QUEUEGUID' AND
         NOT ( gs_msgtab_ext-queueguid IS INITIAL ) .

        CALL METHOD invoke_sequence_moni
          EXPORTING
            line_no = es_row_no-row_id.
      ELSEIF ( e_column_id = 'STATICON' ) OR ( e_column_id = 'ADAPTSTATICON' ).
* list not expanded for this message
* then display the current message
        IF gs_msgtab_ext-expanded = space.
          CLEAR: lv_logsqnbr.

          TRY.
              CALL METHOD cl_xms_persist_adm=>find_last_version_pub
                EXPORTING
                  im_msgguid    = gs_msgtab_ext-msgguid
                  im_pid        = gs_msgtab_ext-pid
                IMPORTING
                  last_version  = lv_version
                  last_logsqnbr = lv_logsqnbr.
            CATCH cx_xms_syserr_persist .               "#EC NO_HANDLER
          ENDTRY.
        ELSE.
          lv_logsqnbr = gs_msgtab_ext-version.
        ENDIF.

        CALL METHOD display_error
          EXPORTING
            msgguid = gs_msgtab_ext-msgguid
            pid     = gs_msgtab_ext-pid
            client  = gs_msgtab_ext-mandt
            version = lv_logsqnbr.
      ELSEIF ( e_column_id = 'ADAPT_TYP' ) OR ( e_column_id = 'ADAPICON' ).
        CALL METHOD invoke_adapter_moni
          EXPORTING
            direction = 'O'
            line_no   = es_row_no-row_id.
      ELSEIF ( e_column_id              =  'ADAPT_TP_I' ).
        CALL METHOD invoke_adapter_moni
          EXPORTING
            direction = 'I'
            line_no   = es_row_no-row_id.
      ELSEIF ( e_column_id              =  'TASK' ).
        DATA: ls_wihead    TYPE swwwihead,
              l_task       TYPE swd_step_t,
              l_wfdkey     TYPE swd_wfdkey,
              lh_wi_handle TYPE REF TO if_swf_run_wim_internal,
              l_nodeid     TYPE swd_nodeid,
              l_answer(1)  TYPE c,
              l_text       TYPE string.
        IF NOT gs_msgtab_ext-wi_id IS INITIAL
          AND NOT gs_msgtab_ext-task IS INITIAL.

          TRY.
              CALL METHOD cl_swf_run_wim_factory=>find_by_wiid
                EXPORTING
                  im_wiid     = gs_msgtab_ext-wi_id
                RECEIVING
                  re_instance = lh_wi_handle.
            CATCH cx_swf_run_wim_enq_failed .
            CATCH cx_swf_run_wim_read_failed .
            CATCH cx_swf_run_wim .
          ENDTRY.

          IF lh_wi_handle IS BOUND.
* get the version of the designed workflow and the node of the current WI_ID
            CALL METHOD lh_wi_handle->get_wi_wfdkey
              RECEIVING
                re_defguid = l_wfdkey.

            l_wfdkey-exetyp = 'S'.

            CALL METHOD lh_wi_handle->get_nodeid
              RECEIVING
                re_nodeid = l_nodeid.

            l_task = gs_msgtab_ext-task.

            l_text = TEXT-wf2.
            REPLACE FIRST OCCURRENCE OF '&1'
              IN l_text WITH l_task.
            REPLACE FIRST OCCURRENCE OF '&2'
              IN l_text WITH l_wfdkey-version.
            REPLACE FIRST OCCURRENCE OF '&3'
              IN l_text WITH l_nodeid.

            CALL FUNCTION 'POPUP_TO_CONFIRM'
              EXPORTING
                titlebar              = TEXT-wf1
                text_question         = l_text
                icon_button_1         = '@OQ@'
                icon_button_2         = '@0W@'
                display_cancel_button = space
                popup_type            = 'ICON_MESSAGE_INFORMATION'
              IMPORTING
                answer                = l_answer.
            IF l_answer = '1'.
* call workflow builder
              CALL FUNCTION 'SWF_XI_BUILDER_PROFILE_SET'.

*        ---- call the workflow-editor
              CALL FUNCTION 'SWD_INVOKE_WORKFLOW_EDITOR'
                EXPORTING
                  im_task_id = l_task
                  im_wfdkey  = l_wfdkey
                  im_command = 'PRE'
                EXCEPTIONS
                  OTHERS     = 0.
            ENDIF.
          ENDIF.

        ENDIF.
      ELSEIF ( e_column_id              =  'WI_ID' ).
        IF NOT gs_msgtab_ext-wi_id IS INITIAL.
          DATA: lh_ccbpm_monitor TYPE REF TO cl_swf_xi_monitor.
          IF cl_swf_xi_monitor=>get_use_nwa( ) IS NOT INITIAL.
            CREATE OBJECT lh_ccbpm_monitor.
            lh_ccbpm_monitor->set_process_instance( im_process_instance = gs_msgtab_ext-wi_id ).
            lh_ccbpm_monitor->call_browser_with_sso(
              EXCEPTIONS
                call_failed = 1
            ).
          ENDIF.
          IF lh_ccbpm_monitor IS NOT BOUND OR "not configured to use NWA
             ( lh_ccbpm_monitor IS BOUND AND sy-subrc IS NOT INITIAL ). "call browser failed
*         fallback to workflow log
            CALL FUNCTION 'SWL_WI_DISPLAY'
              EXPORTING
                wi_id        = gs_msgtab_ext-wi_id
                show_steplog = 'X'
              EXCEPTIONS
                read_failed  = 1
                OTHERS       = 2.
            IF sy-subrc <> 0.
              MESSAGE ID sy-msgid TYPE 'S' NUMBER sy-msgno
                WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
            ENDIF.
          ENDIF.
        ENDIF.
      ELSEIF ( e_column_id = 'XI_PROXY' ).
        IF gs_msgtab_ext-xi_proxy IS NOT INITIAL.
          CALL FUNCTION 'SWF_XMP_DEFINITION_BUILDER'
            EXPORTING
              im_xmp_name  = gs_msgtab_ext-xi_proxy
              im_operation = 'DISPLAY'.
        ENDIF.
      ELSEIF ( e_column_id              =  'BULKMESSAGE' ).
        CALL METHOD invoke_mmf_moni
          EXPORTING
            line_no = es_row_no-row_id.
      ELSEIF e_column_id = 'OB_NAME'.
        invoke_sproxy( itf_name = gs_msgtab_ext-ob_name itf_ns = gs_msgtab_ext-ob_ns ).
      ELSEIF e_column_id = 'IB_NAME'.
        invoke_sproxy( itf_name = gs_msgtab_ext-ib_name itf_ns = gs_msgtab_ext-ib_ns ).
      ENDIF.
    ENDIF.

  ENDMETHOD.                    "LCL_APPLICATION

* method display_text
  METHOD display_text.

    DATA:
      ls_lines         TYPE tline
    , lt_lines         TYPE TABLE OF tline
    , lv_id            TYPE dokhl-id
    , lv_object        TYPE dokhl-object
    , lv_langu         TYPE sy-langu
    , lv_typ           TYPE dokhl-typ VALUE 'E'
    , ls_dokil         TYPE dokil
    , ls_header        TYPE thead
    , lv_lines         TYPE i
    , lv_lines_num(6)  TYPE n
    , lv_lines_char(6) TYPE c
    , i                TYPE i
    , lv_url(100)      TYPE c VALUE 'test.html'
    , lt_html          TYPE TABLE OF htmlline
    , lt_line          TYPE htmlline-tdline
    , lt_msgtab        LIKE gt_msgtab_ext,
      lt_filt_entries  TYPE lvc_t_fidx.
* ---
* determine the number of different selected messages
*    lt_msgtab[] = gt_msgtab[].
*    SORT lt_msgtab BY msgguid.
*    DELETE ADJACENT DUPLICATES FROM lt_msgtab
*      COMPARING msgguid.
    DESCRIBE TABLE gt_msgtab LINES lv_lines.

* prepare the html container for displaying the number of messages
    lv_langu   = sy-langu.
    lv_object  = 'XMB_DUMMY'.
    lv_id      = 'TX'.

    CALL FUNCTION 'DOCU_INIT'
      EXPORTING
        id     = lv_id
        object = lv_object
        langu  = lv_langu
        typ    = lv_typ
      IMPORTING
        xdokil = ls_dokil.

    CALL FUNCTION 'DOCU_READ'
      EXPORTING
        id      = lv_id
        langu   = lv_langu
        object  = lv_object
        typ     = lv_typ
        version = ls_dokil-version
      IMPORTING
        head    = ls_header
      TABLES
        line    = lt_lines.

    ls_lines-tdformat = 'U2'.
    lv_lines_num  = lv_lines.

    WRITE lv_lines_num TO lv_lines_char LEFT-JUSTIFIED NO-ZERO.
    CONCATENATE lv_lines_char TEXT-i02 INTO ls_lines-tdline
      SEPARATED BY space.

* show the number of rows displayed in the grid (BPM)
    IF g_grid_view = c_process_view.
      lt_msgtab[] = gt_msgtab_ext[].
      SORT lt_msgtab BY wi_id.
      DELETE lt_msgtab
        WHERE wi_id IS INITIAL.
      DELETE ADJACENT DUPLICATES FROM lt_msgtab
        COMPARING wi_id.
      DESCRIBE TABLE lt_msgtab LINES lv_lines.

      ls_lines-tdformat = 'U2'.
      lv_lines_num = lv_lines.
      WRITE lv_lines_num TO lv_lines_char LEFT-JUSTIFIED NO-ZERO.

      IF lv_lines_char IS INITIAL.
        lv_lines_char = '0'.
      ENDIF.

      CONCATENATE ls_lines-tdline '/' TEXT-i03 lv_lines_char
        INTO ls_lines-tdline
        SEPARATED BY space.
    ELSE.
      IF init_vers IS INITIAL.
*       check filtered entries - not in proc view and with expanded versions
        CALL METHOD msglist->get_filtered_entries
          IMPORTING
            et_filtered_entries = lt_filt_entries.
        DESCRIBE TABLE lt_filt_entries LINES lv_lines_num.
        IF lv_lines_num GT 0.
          lv_lines_num = lv_lines - lv_lines_num.
          IF ( lv_lines_num IS INITIAL ).
            lv_lines_char = '0'.
          ELSE.
            WRITE lv_lines_num TO lv_lines_char LEFT-JUSTIFIED NO-ZERO.
          ENDIF.
          CONCATENATE ls_lines-tdline '(' lv_lines_char TEXT-i04 ')'
            INTO ls_lines-tdline SEPARATED BY space.
        ENDIF.
      ENDIF.
    ENDIF.

    APPEND ls_lines TO lt_lines.

    CALL FUNCTION 'CONVERT_ITF_TO_HTML'
      EXPORTING
        i_header    = ls_header
        i_funcname  = 'HELP_DOCULINES_SHOW_HTML_LINK'
      TABLES
        t_itf_text  = lt_lines[]
        t_html_text = lt_html[]
      EXCEPTIONS
        OTHERS      = 1.

    IF sy-subrc <> 0.
      EXIT.
    ENDIF.
* the html control is basically NOT accessible and
* the TITLE - created by the html convert - is read by the screen reader
* but NOT displayed in the html control, is deleted here
    LOOP AT lt_html INTO lt_line.
      IF lt_line(7) = '<TITLE>'.
        DELETE lt_html.
      ENDIF.
    ENDLOOP.
    CALL METHOD g_html_viewer->load_data
      IMPORTING
        assigned_url = lv_url
      CHANGING
        data_table   = lt_html[]
      EXCEPTIONS
        OTHERS       = 1.

    IF sy-subrc <> 0.
      EXIT.
    ENDIF.

    CALL METHOD g_html_viewer->show_data
      EXPORTING
        url    = lv_url
      EXCEPTIONS
        OTHERS = 1.

    IF sy-subrc <> 0.
      EXIT.
    ENDIF.

    FREE lt_msgtab[].
  ENDMETHOD.                    "LCL_APPLICATION

  METHOD display_error.
    DATA: l_sxmspmast TYPE sxmspmast,
          l_sxmspvers TYPE sxmspvers,
          l_sxmspprop TYPE sxmspprop,
          l_sxmspxres TYPE sxmspxres.
    DATA: lt_sxmspprop TYPE sxmstprop,
          lt_sxmspres  TYPE sxmstres,
          lt_sxmspxres TYPE sxmstxres,
          lt_sxmspns   TYPE sxmstns.
    DATA: lv_err_code TYPE string,
          lv_err_id   TYPE sxmserrid,
          lv_err_cat  TYPE sxmserrcat,
*          lv_err_val1         TYPE string,
*          lv_err_val2         TYPE string,
*          lv_err_val3         TYPE string,
*          lv_err_val4         TYPE string,
*          lv_err_lang         TYPE spras,
*          lv_main_doc         TYPE string.
          lv_href     TYPE string.
    DATA: lv_error .

    TRY.
        CALL METHOD persist->read_persist_tab_all_pub
*          call method persist->read_persist_tab_version
          EXPORTING
            im_msgguid = msgguid
            im_pid     = pid
            im_version = version
            im_client  = client
          IMPORTING
            ex_pmast   = l_sxmspmast
            ex_pvers   = l_sxmspvers
            ex_tprop   = lt_sxmspprop
            ex_tres    = lt_sxmspres
            ex_txres   = lt_sxmspxres
            ex_tns     = lt_sxmspns.

      CATCH cx_xms_syserr_persist INTO oref.
*        text = oref->get_text( ).
*        MESSAGE e100(xms_adm) WITH text.
        MESSAGE oref TYPE 'S' DISPLAY LIKE 'E'.
    ENDTRY.
    lv_error = space.
    LOOP AT lt_sxmspprop INTO l_sxmspprop
      WHERE ( nsuri  = cl_xms_system_error=>nsuri OR
              nsuri  = if_xms_msghdr30_error=>co_nsuri )
          AND ( lcname = cl_xms_system_error=>lcname OR
          lcname = if_xms_msghdr30_error=>co_lcname )
      AND   NOT content IS INITIAL.

      IF error IS INITIAL.
        factory = cl_xms_factory=>createinstance( ).

        message_factory = factory->createmessagefactory( ).

        message_registry = factory->createmessageregistry( ).

        cl_xms_main=>set_message_registry( message_registry ).

        xmlsource = message_factory->createxmlsource( ).

        CREATE OBJECT error.

      ENDIF.

      lv_error = 'X' .
      xmlsource->setstring( value = l_sxmspprop-content ).

      TRY.
          error->if_xms_prop~readfromxmlsource(
            value = xmlsource ).
        CATCH cx_xms_exception.                         "#EC NO_HANDLER
        CATCH cx_xms_system_error.                      "#EC NO_HANDLER
      ENDTRY.

      CALL METHOD error->get_code
        IMPORTING
          ex_code = lv_err_code
          ex_id   = lv_err_id.
      lv_err_cat = error->get_category( ).
    ENDLOOP.

    IF lv_error = 'X' AND
     lv_err_id  = if_xms_msghdr30_error=>co_id_application_error
     AND lv_err_cat = if_xms_msghdr30_error=>co_cat_applicationcall.
      LOOP AT lt_sxmspprop INTO l_sxmspprop
        WHERE ( nsuri  = cl_xms_manifest=>nsuri OR
                nsuri  = if_xms_msghdr30_manifest=>co_nsuri )
        AND   ( lcname = cl_xms_manifest=>lcname OR
                lcname = if_xms_msghdr30_manifest=>co_lcname ).
        IF manifest IS INITIAL.
          CREATE OBJECT manifest.
        ENDIF.
        xmlsource->setstring( value = l_sxmspprop-content ).
        TRY.
            manifest->if_xms_prop~readfromxmlsource(
              value = xmlsource ).
          CATCH cx_xms_exception.                       "#EC NO_HANDLER
          CATCH cx_xms_system_error.                    "#EC NO_HANDLER
        ENDTRY.
        mt = manifest->get_payload_refs( ) .
        LOOP AT mt INTO ms.
          IF ms-type = if_xms_msghdr30_manifest=>co_payloadtype_main.
            lv_href  = ms-href.
          ENDIF.
        ENDLOOP.
      ENDLOOP.
      LOOP AT lt_sxmspxres INTO l_sxmspxres
        WHERE resname = lv_href.

        IF xstrlen( l_sxmspxres-rescontent ) <= 100000.
          CALL METHOD cl_proxy_fault_longtext=>show
            EXPORTING
              fault_data = l_sxmspxres-rescontent.
        ELSE.
          MESSAGE i101(xms_adm) WITH TEXT-190 TEXT-191.
        ENDIF.

      ENDLOOP.

    ELSEIF lv_error = 'X'.
      CALL METHOD error->display_text( ).
    ENDIF.

  ENDMETHOD.             "display_error


* method display_childs
  METHOD display_childs.


    DATA:
      lt_index_rows TYPE lvc_t_row
    , lt_row_no     TYPE lvc_t_roid
    , gs_row_no     TYPE lvc_s_roid
    , wa            TYPE gt_msgguid_sel
    , lt_msgguid    TYPE TABLE OF gt_msgguid_sel
    , l_child       TYPE c
    , l_life        TYPE c
    .
* ---
* read the specified row
    CALL METHOD msglist->get_selected_rows
      IMPORTING
        et_index_rows = lt_index_rows
        et_row_no     = lt_row_no.
    READ TABLE lt_row_no INDEX 1 TRANSPORTING NO FIELDS.
    IF sy-subrc = 0.
      REFRESH lt_msgguid.
      wa-sign = 'I'.
      wa-option = 'EQ'.
      LOOP AT lt_row_no INTO gs_row_no.
        READ TABLE gt_msgtab_ext INTO gs_msgtab_ext INDEX gs_row_no-row_id.
        wa-low = gs_msgtab_ext-message_id.
        IF gs_msgtab_ext-pid = 'EVENT'.
          l_child = 'X'.
        ENDIF.
        APPEND wa TO lt_msgguid.
      ENDLOOP.
* delete duplicate messages (BPM)
      SORT lt_msgguid BY low.
      DELETE ADJACENT DUPLICATES FROM lt_msgguid
        COMPARING low.
      l_life = 'X'.
      IF g_grid_view = c_process_view.
        SUBMIT rsxmb_select_messages
          WITH default = space
          WITH process = 'X'
          WITH msgguid  IN lt_msgguid
          WITH lifecycl = l_life
          WITH ev_chlds = l_child
          AND RETURN.
      ELSE.
        SUBMIT rsxmb_select_messages
          WITH msgguid  IN lt_msgguid
          WITH lifecycl = l_life
          WITH ev_chlds = l_child
          AND RETURN.
      ENDIF.

    ELSE.
      MESSAGE s034(xms_adm) DISPLAY LIKE 'E'.
    ENDIF.

  ENDMETHOD.                    "LCL_APPLICATION

* method get_perspective (BPM)
  METHOD get_perspective.
*   exporting view type c.
    view = g_grid_view.

  ENDMETHOD.                    "get_perspective

  METHOD set_focus.
    CALL METHOD cl_gui_alv_grid=>set_focus
      EXPORTING
        control = msglist
*     EXCEPTIONS
*       CNTL_ERROR        = 1
*       CNTL_SYSTEM_ERROR = 2
*       others  = 3
      .
    IF sy-subrc <> 0.
*     MESSAGE ID SY-MSGID TYPE SY-MSGTY NUMBER SY-MSGNO
*                WITH SY-MSGV1 SY-MSGV2 SY-MSGV3 SY-MSGV4.
    ENDIF.
  ENDMETHOD.                    "set_focus

* method get_bpm_fields (BPM)
  METHOD get_bpm_fields.
*        importing msgline like gs_msgtab_ext
*        exporting msgtab like gt_msgtab_ext.

    DATA: lt_process    TYPE  swfxiprocess_t,
          ls_process    LIKE LINE OF lt_process,
          ls_task       TYPE  sww_task,
          ls_bpm_fields TYPE swfxiapiptysrv,
          ls_msgtab     LIKE LINE OF msgtab.

    IF msgline-msgguid IS INITIAL.
      APPEND msgline TO msgtab.
      FREE lt_process[].
*      FREE lt_task[].
      EXIT.
    ENDIF.

    IF msgline-adapt_typ <> 'PE' AND msgline-adapt_tp_i <> 'PE'
* MB synch/asynch bridge
     AND msgline-adapt_typ <> cl_xms_internal_attributes=>co_val_adapter_syn_asyn_bridge
     AND msgline-adapt_tp_i <> cl_xms_internal_attributes=>co_val_adapter_syn_asyn_bridge.
      APPEND msgline TO msgtab.
      FREE lt_process[].
      EXIT.
    ENDIF.

    CALL FUNCTION 'SWF_XI_MESSAGE_PROCESSES_GET'
      EXPORTING
        im_msgguid = msgline-msgguid
      IMPORTING
        ex_process = lt_process.

    IF lt_process[] IS INITIAL.
      APPEND msgline TO msgtab.
      FREE lt_process[].
      EXIT.
    ENDIF.

    LOOP AT lt_process INTO ls_process.
      ls_task = ls_process-wi_rh_task.

      CALL FUNCTION 'SWF_XI_PROCESS_GET_PARTY_SERV'
        EXPORTING
          iv_task          = ls_task
*         it_task          = lt_task
        IMPORTING
          ev_party_service = ls_bpm_fields
*         et_party_service = lt_bpm_fields
        .

      CLEAR ls_msgtab.
      ls_msgtab = msgline.

      MOVE-CORRESPONDING ls_bpm_fields TO ls_msgtab.
      ls_msgtab-wi_id = ls_process-wi_id.
      ls_msgtab-xi_proxy = ls_process-xi_proxy.

      APPEND ls_msgtab TO msgtab.
    ENDLOOP.

    FREE lt_process[].
  ENDMETHOD.                    "get_bpm_fields

* method DISPLAY_STATUS_SINGLE
  METHOD display_status_single.
*   changing msgtab type sxmsmsgdsp.

    DATA: l_icon          TYPE tv_image.

* set status
*-----set status of outbound adapter

*   At first set default icon for all cases.
*   Messages without adapter status and such entries for lower versions
*   should not display adapter state
    msgtab-adapicon       = icon_space.

* recorded
    IF  msgtab-adapt_stat = cl_xms_persist=>co_stat_adap_recorded
      AND   msgtab-msgstate   = cl_xms_persist=>co_stat_processed.
      msgtab-adapicon       = icon_release.
      msgtab-adapicon+3(2)  = '\Q'.
      msgtab-adapicon+5(40) = TEXT-046.
      msgtab-adapicon+45(1) = '@'.

* processing
    ELSEIF msgtab-adapt_stat = cl_xms_persist=>co_stat_adap_processing.
      msgtab-adapicon       = icon_time.
      msgtab-adapicon+3(2)  = '\Q'.
      msgtab-adapicon+5(40) = TEXT-097.
      msgtab-adapicon+45(1) = '@'.

* processed (rfc, others?)
    ELSEIF  msgtab-adapt_stat = cl_xms_persist=>co_stat_adap_processed
      AND   msgtab-msgstate   = cl_xms_persist=>co_stat_processed.
      msgtab-adapicon       = icon_complete.
      msgtab-adapicon+3(2)  = '\Q'.
      msgtab-adapicon+5(40) = TEXT-062.
      msgtab-adapicon+45(1) = '@'.

* error (rfc, others?)
    ELSEIF msgtab-adapt_stat = cl_xms_persist=>co_stat_adap_error
      AND   msgtab-msgstate   = cl_xms_persist=>co_stat_processed.
      msgtab-adapicon       = icon_defect.
      msgtab-adapicon+3(2)  = '\Q'.
      msgtab-adapicon+5(40) = TEXT-061.
      msgtab-adapicon+45(1) = '@'.
    ENDIF.

*-----set status of outbound queue
    CASE msgtab-queuestate.

      WHEN cl_xms_persist=>co_stat_queue_stop.
        l_icon       = icon_breakpoint.
        l_icon+3(2)  = '\Q'.
        l_icon+5(40) = TEXT-q01.
        l_icon+45(1) = '@'.
      WHEN cl_xms_persist=>co_stat_queue_error.
        l_icon       = icon_led_red.
        l_icon+3(2)  = '\Q'.
        l_icon+5(40) = TEXT-q02.
        l_icon+45(1) = '@'.
      WHEN cl_xms_persist=>co_stat_queue_waiting.
        l_icon       = icon_led_yellow.
        l_icon+3(2)  = '\Q'.
        l_icon+5(40) = TEXT-q03.
        l_icon+45(1) = '@'.
      WHEN cl_xms_persist=>co_stat_queue_processing.
        l_icon       = icon_led_green.
        l_icon+3(2)  = '\Q'.
        l_icon+5(40) = TEXT-q04.
        l_icon+45(1) = '@'.
      WHEN OTHERS.
        l_icon       = icon_space.
    ENDCASE.
    msgtab-queueicon = l_icon.

    msgtab-queueicon = l_icon.

*-----set status of job
    CASE msgtab-status.

      WHEN 'X'.
        l_icon       = icon_led_yellow.
        l_icon+3(2)  = '\Q'.
        l_icon+5(40) = TEXT-j01.
        l_icon+45(1) = '@'.
      WHEN 'D'.
        l_icon       = icon_okay.
        l_icon+3(2)  = '\Q'.
        l_icon+5(40) = TEXT-j02.
        l_icon+45(1) = '@'.
      WHEN OTHERS.
        l_icon       = icon_space.
    ENDCASE.
    msgtab-jobicon = l_icon.

*-----set status of message

    CALL FUNCTION 'SXMB_GET_ICON_FOR_MSG_STATE'
      EXPORTING
        im_state           = msgtab-msgstate
        im_commit_flag     = msgtab-commitact
        im_restart_version = msgtab-rest_vers
        im_msgtype         = msgtab-msgtype
      IMPORTING
        ex_icon            = l_icon.

    msgtab-staticon = l_icon.

*additional column for IDOC adapter status
    DATA: adap_msgstate    TYPE sxmspmstat
          ,l_icon_adap_stat TYPE tv_image.


    CALL METHOD cl_sxmb_agg_xpi_status=>add_adapter_state
      EXPORTING
        im_msgstate   = msgtab-msgstate
        im_adapt_stat = msgtab-adapt_stat
        im_adapt_type = msgtab-adapt_typ
      RECEIVING
        re_msgstate   = adap_msgstate.

    CALL FUNCTION 'SXMB_GET_ICON_FOR_MSG_STATE'
      EXPORTING
        im_state           = adap_msgstate
        im_commit_flag     = msgtab-commitact
        im_restart_version = msgtab-rest_vers
        im_msgtype         = msgtab-msgtype
      IMPORTING
        ex_icon            = l_icon_adap_stat.

    msgtab-adaptstaticon = l_icon_adap_stat.

*-set status of acknowledgement
* messages with no acknowledgement status
    IF msgtab-ack_state IS INITIAL.
      msgtab-ackstaticon       = icon_space.

* messages waiting for audit message
    ELSEIF  msgtab-ack_state = if_ws_acknowledgment=>co_stat_ack_not_yet.

      msgtab-ackstaticon       = icon_message_question_small.
      msgtab-ackstaticon+3(2)  = '\Q'.
      msgtab-ackstaticon+5(40) = TEXT-015.
      msgtab-ackstaticon+45(1) = '@'.

* audit message is ok
    ELSEIF msgtab-ack_state = if_ws_acknowledgment=>co_stat_ack_app_ok OR
            msgtab-ack_state = if_ws_acknowledgment=>co_stat_ack_sys_ok.
      msgtab-ackstaticon       = icon_allow.
      msgtab-ackstaticon+3(2)  = '\Q'.
      msgtab-ackstaticon+5(40) = TEXT-069.
      msgtab-ackstaticon+45(1) = '@'.

* audit message with system error (transient)
    ELSEIF msgtab-ack_state = if_ws_acknowledgment=>co_stat_ack_sys_error_trans.
      msgtab-ackstaticon       = icon_reject.
      msgtab-ackstaticon+3(2)  = '\Q'.
      msgtab-ackstaticon+5(40) = TEXT-070.
      msgtab-ackstaticon+45(1) = '@'.

* audit message with system error (final)
    ELSEIF msgtab-ack_state = if_ws_acknowledgment=>co_stat_ack_sys_error_final.
      msgtab-ackstaticon       = icon_reject.
      msgtab-ackstaticon+3(2)  = '\Q'.
      msgtab-ackstaticon+5(40) = TEXT-070.
      msgtab-ackstaticon+45(1) = '@'.

* audit message with application error (transient)
    ELSEIF msgtab-ack_state = if_ws_acknowledgment=>co_stat_ack_app_error_trans.
      msgtab-ackstaticon       = icon_reject.
      msgtab-ackstaticon+3(2)  = '\Q'.
      msgtab-ackstaticon+5(40) = TEXT-071.
      msgtab-ackstaticon+45(1) = '@'.

* audit message with application error (final)
    ELSEIF msgtab-ack_state = if_ws_acknowledgment=>co_stat_ack_app_error_final.
      msgtab-ackstaticon       = icon_reject.
      msgtab-ackstaticon+3(2)  = '\Q'.
      msgtab-ackstaticon+5(40) = TEXT-071.
      msgtab-ackstaticon+45(1) = '@'.

* more than one receivers found
    ELSEIF msgtab-ack_state = if_ws_acknowledgment=>co_stat_ack_sys_branch.
      msgtab-ackstaticon       = icon_page_right.
      msgtab-ackstaticon+3(2)  = '\Q'.
      msgtab-ackstaticon+5(40) = TEXT-029.
      msgtab-ackstaticon+45(1) = '@'.

* message accecpted
    ELSEIF msgtab-ack_state = if_xms_persist_const=>co_stat_ack_cancel.
      msgtab-ackstaticon       = icon_set_state.
      msgtab-ackstaticon+3(2)  = '\Q'.
      msgtab-ackstaticon+5(40) = TEXT-085.
      msgtab-ackstaticon+45(1) = '@'.

* no acknowledgment
    ELSEIF msgtab-ack_state = if_ws_acknowledgment=>co_stat_ack_not_supported.
      msgtab-ackstaticon       = icon_action_fault.
      msgtab-ackstaticon+3(2)  = '\Q'.
      msgtab-ackstaticon+5(40) = TEXT-086.
      msgtab-ackstaticon+45(1) = '@'.

* no acknowledgment
    ELSEIF msgtab-ack_state = if_ws_acknowledgment=>co_stat_ack_undefined.
      msgtab-ackstaticon       = icon_message_question_small.
      msgtab-ackstaticon+3(2)  = '\Q'.
      msgtab-ackstaticon+5(40) = TEXT-137.
      msgtab-ackstaticon+45(1) = '@'.
    ENDIF.


    IF msgtab-reorg = cl_xms_persist=>co_reorg_ini.
      msgtab-reorgicon       = icon_space.
    ELSEIF msgtab-reorg = cl_xms_persist=>co_reorg_mfa.
      msgtab-reorgicon       = icon_packing.
      msgtab-reorgicon+3(2)  = '\Q'.
      msgtab-reorgicon+5(40) = TEXT-107.
      msgtab-reorgicon+45(1) = '@'.
    ELSEIF msgtab-reorg = cl_xms_persist=>co_reorg_arc.
      msgtab-reorgicon       = icon_unpack.
      msgtab-reorgicon+3(2)  = '\Q'.
      msgtab-reorgicon+5(40) = TEXT-108.
      msgtab-reorgicon+45(1) = '@'.
    ELSE.
      msgtab-reorgicon       = icon_dummy.
      msgtab-reorgicon+3(2)  = '\Q'.
      msgtab-reorgicon+5(40) = msgtab-reorg.
      msgtab-reorgicon+45(1) = '@'.
    ENDIF.

* set error label as calculation from error category and error code
    DATA: tmp_err_label_id      TYPE sxmserrlabelid,
          tmp_error_label_table TYPE STANDARD TABLE OF sxmsaggerrlbltxt,
          ts_error_label        LIKE LINE OF tmp_error_label_table.

    tmp_err_label_id = cl_sxmb_agg_errlabel=>get_related_errlabelid(
      iv_errcat  = msgtab-errcat
      iv_errcode = msgtab-errcode ).

    IF tmp_err_label_id IS NOT INITIAL.

      READ TABLE gt_error_label_table TRANSPORTING NO FIELDS
                 WITH KEY errlabelid = tmp_err_label_id.
      IF sy-subrc NE 0.
        TRY.
            cl_sxmb_agg_errlabel=>get_errlabel_attributes(
              EXPORTING
                iv_langu        = space
                iv_errlabelid   = tmp_err_label_id
              IMPORTING
                et_errlabel_txt = tmp_error_label_table ).
          CATCH cx_sxmb_agg_errlabel.
            CLEAR tmp_error_label_table.
        ENDTRY.
        APPEND LINES OF tmp_error_label_table TO gt_error_label_table.
      ENDIF.

      READ TABLE gt_error_label_table INTO ts_error_label
                 WITH KEY spras      = sy-langu
                          errlabelid = tmp_err_label_id.
      IF sy-subrc NE 0.
        READ TABLE gt_error_label_table INTO ts_error_label
                   WITH KEY spras      = 'E'
                            errlabelid = tmp_err_label_id.
      ENDIF.
      msgtab-errlabel = ts_error_label-errlabeltxt.

***********************************************************************
*   This is a preliminary fix only! It only fixes displaying error
*   labels even if the message is successful after restart. The displayed
*   error label correlates with the former error situation.
***********************************************************************
      IF gt_state_success[] IS INITIAL.
        CALL FUNCTION 'SXMB_GET_STATUS_LIST'
          EXPORTING
            im_stat_type = cl_xms_persist_adm=>co_mstat_type_executed
          IMPORTING
            ex_mstat_tab = gt_state_success.
      ENDIF.
      READ TABLE gt_state_success WITH KEY table_line = msgtab-msgstate TRANSPORTING NO FIELDS.
      IF sy-subrc = 0.
        CLEAR msgtab-errlabel.
      ENDIF.

    ENDIF.
***********************************************************************
*   END of preliminary fix.
***********************************************************************

***********************************************************************
*   This is a preliminary fix only! It only fixes displaying error
*   labels even if the message is successful after restart. The displayed
*   error label correlates with the former error situation.
***********************************************************************
    IF gt_state_success[] IS INITIAL.
      CALL FUNCTION 'SXMB_GET_STATUS_LIST'
        EXPORTING
          im_stat_type = cl_xms_persist_adm=>co_mstat_type_executed
        IMPORTING
          ex_mstat_tab = gt_state_success.
    ENDIF.
    READ TABLE gt_state_success WITH KEY table_line = msgtab-msgstate TRANSPORTING NO FIELDS.
    IF sy-subrc = 0.
      CLEAR msgtab-errlabel.
    ENDIF.
***********************************************************************
*   END of preliminary fix.
***********************************************************************

***********************************************************************
*   This is a preliminary fix only! It only fixes displaying error
*   labels even if the message is successful after restart. The displayed
*   error label correlates with the former error situation.
***********************************************************************
    IF gt_state_success[] IS INITIAL.
      CALL FUNCTION 'SXMB_GET_STATUS_LIST'
        EXPORTING
          im_stat_type = cl_xms_persist_adm=>co_mstat_type_executed
        IMPORTING
          ex_mstat_tab = gt_state_success.
    ENDIF.
    READ TABLE gt_state_success WITH KEY table_line = msgtab-msgstate TRANSPORTING NO FIELDS.
    IF sy-subrc = 0.
      CLEAR msgtab-errlabel.
    ENDIF.
***********************************************************************
*   END of preliminary fix.
***********************************************************************

***********************************************************************
*   This is a preliminary fix only! It only fixes displaying error
*   labels even if the message is successful after restart. The displayed
*   error label correlates with the former error situation.
***********************************************************************
    IF gt_state_success[] IS INITIAL.
      CALL FUNCTION 'SXMB_GET_STATUS_LIST'
        EXPORTING
          im_stat_type = cl_xms_persist_adm=>co_mstat_type_executed
        IMPORTING
          ex_mstat_tab = gt_state_success.
    ENDIF.
    READ TABLE gt_state_success WITH KEY table_line = msgtab-msgstate TRANSPORTING NO FIELDS.
    IF sy-subrc = 0.
      CLEAR msgtab-errlabel.
    ENDIF.
***********************************************************************
*   END of preliminary fix.
***********************************************************************

* set type text
    IF msgtab-msgtype = 'A'.
      msgtab-typetext = TEXT-020.
    ELSEIF msgtab-msgtype = 'S'.
      msgtab-typetext = TEXT-021.
    ENDIF.

* only display the internal queue-id for the last version entry
    IF msgtab-expanded = 'X'.
      CLEAR: msgtab-queueint.
    ENDIF.
  ENDMETHOD.                    "DISPLAY_STATUS_SINGLE

  METHOD exclude_toolbar_func.
* delete functions from ALV toolbar
*    gs_ui_func = '&SUMC'.
*    APPEND gs_ui_func TO gt_ui_func.
*    gs_ui_func = '&MB_SUM'.
*    APPEND gs_ui_func TO gt_ui_func.
*    gs_ui_func = '&SUBTOT'.
*    APPEND gs_ui_func TO gt_ui_func.
    gs_ui_func = '&REFRESH'.
    APPEND gs_ui_func TO gt_ui_func.
    gs_ui_func = '&LOCAL&APPEND'.
    APPEND gs_ui_func TO gt_ui_func.
    gs_ui_func = '&LOCAL&COPY'.
    APPEND gs_ui_func TO gt_ui_func.
    gs_ui_func = '&LOCAL&COPY_ROW'.
    APPEND gs_ui_func TO gt_ui_func.
    gs_ui_func = '&LOCAL&CUT'.
    APPEND gs_ui_func TO gt_ui_func.
    gs_ui_func = '&LOCAL&DELETE_ROW'.
    APPEND gs_ui_func TO gt_ui_func.
    gs_ui_func = '&LOCAL&INSERT_ROW'.
    APPEND gs_ui_func TO gt_ui_func.
    gs_ui_func = '&LOCAL&MOVE_ROW'.
    APPEND gs_ui_func TO gt_ui_func.
    gs_ui_func = '&LOCAL&PASTE'.
    APPEND gs_ui_func TO gt_ui_func.
    gs_ui_func = '&LOCAL&PASTE_NEW_ROW'.
    APPEND gs_ui_func TO gt_ui_func.
    gs_ui_func = '&LOCAL&UNDO'.
    APPEND gs_ui_func TO gt_ui_func.
    gs_ui_func = '&GRAPH'.
    APPEND gs_ui_func TO gt_ui_func.
    gs_ui_func = '&INFO'.
    APPEND gs_ui_func TO gt_ui_func.
    gs_ui_func = '&CHECK'.
    APPEND gs_ui_func TO gt_ui_func.
  ENDMETHOD.                    "exclude_toolbar_func


* method admin_check
  METHOD admin_check.
    DATA: ls_address TYPE ssximoni_address.
    DATA: l_allowed  TYPE sxmsflag,
          l_activity TYPE activ_auth.

    IF p_action = 'C'.
      l_activity = 'A3'.
    ELSEIF p_action = 'R'.
      l_activity = '16'.
    ENDIF.

* first, test inbound permission
    ls_address-party = p_master-ib_party.
    ls_address-party_type = p_master-ib_party_type.
    ls_address-party_agency = p_master-ib_party_agency.
    ls_address-service = p_master-ib_system.
    ls_address-interface = p_master-ib_name.
    ls_address-interface_namespace = p_master-ib_ns.


    CLEAR p_allowed.

    CALL FUNCTION 'SXMB_MONI_CHECK_AUTHORITY'
      EXPORTING
        im_activity      = l_activity
        im_address       = ls_address
      IMPORTING
        ex_authority     = l_allowed
      EXCEPTIONS
        invalid_activity = 1
        OTHERS           = 2.
    IF sy-subrc <> 0 OR l_allowed = if_xms_main_const=>co_false.
      p_allowed = space.
    ELSE.
      p_allowed = 'X'.
    ENDIF.

* if access is forbidden for inbound and outbound values are set, test outbound permission
    IF p_allowed IS INITIAL AND
    ( p_master-ob_party IS NOT INITIAL OR
      p_master-ob_party_type IS NOT INITIAL OR
      p_master-ob_party_agency IS NOT INITIAL OR
      p_master-ob_system IS NOT INITIAL OR
      p_master-ob_name IS NOT INITIAL OR
      p_master-ob_ns IS NOT INITIAL ).

      ls_address-party = p_master-ob_party.
      ls_address-party_type = p_master-ob_party_type.
      ls_address-party_agency = p_master-ob_party_agency.
      ls_address-service = p_master-ob_system.
      ls_address-interface = p_master-ob_name.
      ls_address-interface_namespace = p_master-ob_ns.

      CALL FUNCTION 'SXMB_MONI_CHECK_AUTHORITY'
        EXPORTING
          im_activity      = l_activity
          im_address       = ls_address
        IMPORTING
          ex_authority     = l_allowed
        EXCEPTIONS
          invalid_activity = 1
          OTHERS           = 2.
      IF sy-subrc <> 0 OR l_allowed = if_xms_main_const=>co_false.
        p_allowed = space.
      ELSE.
        p_allowed = 'X'.
      ENDIF.
    ENDIF.

  ENDMETHOD.                    " auth_check

* method display_payload_check
  METHOD display_payload_check.
    DATA: ls_address TYPE ssximoni_address,
          l_allowed  TYPE sxmsflag.

* first, test inbound permission
    ls_address-party = p_master-ib_party.
    ls_address-party_type = p_master-ib_party_type.
    ls_address-party_agency = p_master-ib_party_agency.
    ls_address-service = p_master-ib_system.
    ls_address-interface = p_master-ib_name.
    ls_address-interface_namespace = p_master-ib_ns.

    CLEAR p_allowed.

    CALL FUNCTION 'SXMB_MONI_CHECK_AUTHORITY'
      EXPORTING
        im_activity      = p_activity
        im_address       = ls_address
      IMPORTING
        ex_authority     = l_allowed
      EXCEPTIONS
        invalid_activity = 1
        OTHERS           = 2.
    IF sy-subrc <> 0 OR l_allowed = if_xms_main_const=>co_false.
      p_allowed = space.
    ELSE.
      p_allowed = 'X'.
    ENDIF.

* if access is forbidden for inbound and outbound values are set, test outbound permission
    IF p_allowed IS INITIAL AND
    ( p_master-ob_party IS NOT INITIAL OR
      p_master-ob_party_type IS NOT INITIAL OR
      p_master-ob_party_agency IS NOT INITIAL OR
      p_master-ob_system IS NOT INITIAL OR
      p_master-ob_name IS NOT INITIAL OR
      p_master-ob_ns IS NOT INITIAL ).

      ls_address-party = p_master-ob_party.
      ls_address-party_type = p_master-ob_party_type.
      ls_address-party_agency = p_master-ob_party_agency.
      ls_address-service = p_master-ob_system.
      ls_address-interface = p_master-ob_name.
      ls_address-interface_namespace = p_master-ob_ns.

      CALL FUNCTION 'SXMB_MONI_CHECK_AUTHORITY'
        EXPORTING
          im_activity      = p_activity
          im_address       = ls_address
        IMPORTING
          ex_authority     = l_allowed
        EXCEPTIONS
          invalid_activity = 1
          OTHERS           = 2.
      IF sy-subrc <> 0 OR l_allowed = if_xms_main_const=>co_false.
        p_allowed = space.
      ELSE.
        p_allowed = 'X'.
      ENDIF.
    ENDIF.
  ENDMETHOD.                    " display_payload_check

*  method get_idoc_messages.
*    data: lt_idocnum type ztn_idocnumber_t,
*          ls_idocnum type ztn_idocnumber,
*          lt_idoctype type ztn_idoctype_t,
*          ls_idoctype type ztn_idoctype,
*          ls_msgguid_sel type gt_msgguid_sel,
*          lv_direction type ztn_msg_direction,
*          lt_msgguids type sxmsmguidt.
*
*    clear ls_msgguid_sel.
*    loop at idocnum into ls_msgguid_sel.
*      replace all occurrences of '-' in ls_msgguid_sel-low with ''.
*      condense ls_msgguid_sel-low no-gaps.
*
*      if ls_msgguid_sel-low co '0123456789abcdefABCDEF '.
*        clear ls_idocnum.
*        ls_idocnum-number = ls_msgguid_sel-low.
*        append ls_idocnum to lt_idocnum.
*      endif.
*    endloop.
*
*    clear ls_msgguid_sel.
*    loop at idoctype into ls_msgguid_sel.
*      replace all occurrences of '-' in ls_msgguid_sel-low with ''.
*      condense ls_msgguid_sel-low no-gaps.
*
*      if ls_msgguid_sel-low co '0123456789abcdefABCDEF '.
*        clear ls_idoctype.
*        ls_idoctype-idoc_type = ls_msgguid_sel-low.
*        append ls_idoctype to lt_idoctype.
*      endif.
*    endloop.
*
*    if adpttpin eq 'IDOC' and adapttyp eq 'IDOC'.
*      lv_direction = 'BOTH'.
*    elseif adpttpin eq 'IDOC'.
*      lv_direction = 'INBOUND'.
*    elseif adapttyp eq 'IDOC'.
*      lv_direction = 'OUTBOUND'.
*    else.
*      lv_direction = 'BOTH'.
*    endif.
*
*    call function 'ZTN_IDX_SEARCH_FM'
*      exporting
*        it_numbers   = lt_idocnum
*        it_types     = lt_idoctype
*        iv_direction = lv_direction
*      importing
*        et_messages  = msgguids.
*
*  endmethod.                    "get_idoc_messages

ENDCLASS.                    "LCL_APPLICATION IMPLEMENTATION
