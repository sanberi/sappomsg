*&---------------------------------------------------------------------*
*&  Include           RSXMB_SEL_EV_APPL
*&---------------------------------------------------------------------*

class lcl_app_event definition.
  public section.
    data:
       l_str type string.
    methods:
      constructor
    , display_error
    , create_event_list
    .
  private section.
    data:
      g_splitter         type ref to cl_gui_splitter_container
    , g_container_1      type ref to cl_gui_container
    , g_container_2      type ref to cl_gui_container
    , g_html_viewer      type ref to cl_gui_html_viewer
    , msglist            type ref to cl_gui_alv_grid
    , gt_fieldcat        type lvc_t_fcat
    , gs_fieldcat        type lvc_s_fcat
    , gs_layout          type lvc_s_layo
    , g_grid_view type c.
* ---
    methods:
      on_hotspot_click
        for event hotspot_click of cl_gui_alv_grid
          importing e_row_id e_column_id es_row_no,
      on_double_click
        for event double_click of cl_gui_alv_grid
          importing e_row e_column es_row_no,
      on_after_user_command
        for event after_user_command of cl_gui_alv_grid
          importing e_ucomm e_saved e_not_processed
   .

endclass.                    "lcl_app2 DEFINITION

*----------------------------------------------------------------------*
*       CLASS lcl_application IMPLEMENTATION
*----------------------------------------------------------------------*
*
*----------------------------------------------------------------------*
class lcl_app_event implementation.

  method constructor.
* 1) build_list        Tabelle der treffer erstellen
* 2) create_list       aufbau custom container, feldkatalogs

    call method create_event_list.
*      exporting
*        no_grid_refresh = 'X'.

* 3) disply_list       anzeigen des containers
*      call method display_list.
  endmethod.                    "constructor
*
  method display_error.
  endmethod.                    "display_error
  method create_event_list.

    create object g_app_event.

    create object g_custom_app2
      exporting
        container_name              = 'EVLIST'
      exceptions
        cntl_error                  = 1
        cntl_system_error           = 2
        create_error                = 3
        lifetime_error              = 4
        lifetime_dynpro_dynpro_link = 5.
    if sy-subrc <> 0.
      message a000(tree_control_msg).
    endif.
** create control
** divide the container into 2 parts
*    create object g_splitter
*      exporting
*        parent  = g_custom_app2
*        rows    = 2
*        columns = 1
*      exceptions
*        others  = 1.
*    if sy-subrc <> 0.
*      message a000(tree_control_msg).
*    endif.
*    call method g_splitter->set_row_height
*      exporting
*        id     = 1
*        height = 10.
** assign control to container
** left side is reserved for the tree control
*    call method g_splitter->get_container
*      exporting
*        row       = 1
*        column    = 1
*      receiving
*        container = g_container_1.

  endmethod.                    "create_event_list
  method on_hotspot_click.
  endmethod.                    "on_hotspot_click
*
  method on_double_click.
  endmethod.                    "on_double_click
*
  method on_after_user_command.
  endmethod.                    "on_after_user_command
endclass.                    "lcl_application IMPLEMENTATION
