*----------------------------------------------------------------------*
* INCLUDE RSXMB_SEL_MSG_I01                                          *
*----------------------------------------------------------------------*
*----------------------------------------------------------------------*
*   Module  PAI_100  INPUT
*----------------------------------------------------------------------*
*   perform on function selection
*----------------------------------------------------------------------*
module pai_100 input.

  case ok_code.

* go back - leave program
    when 'BACK' or '%RW' or 'KILL'.
      export g_sel_tab to memory id 'RSXMB_SEL_MSG_SEL_TAB'.
      leave to screen 0.

* refresh
    when 'RFSH'.
      call method g_application->get_scroll_info.
      call method g_application->build_list.
      call method g_application->display_list.
      call method g_application->refresh. " - confuses linecolor value, for reasons inside ALV API. Not necesarry here.
      call method g_application->set_scroll_info.

* version
    when 'VERSION'.
      call method g_application->get_scroll_info.
      call method g_application->get_selected_row.
      call method g_application->set_scroll_info.

* compare versions
    when 'VERSCOMP'.
      call method g_application->get_scroll_info.
      call method g_application->compare_versions.
      call method g_application->set_scroll_info.

* compare versions
    when 'ADPI'.
      call method g_application->get_scroll_info.
      call method g_application->show_adapter_moni( 'I' ).
      call method g_application->set_scroll_info.

* compare versions
    when 'ADPO'.
      call method g_application->get_scroll_info.
      call method g_application->show_adapter_moni( 'O' ).
      call method g_application->set_scroll_info.

* compare versions
    when 'QUEUE'.
      call method g_application->get_scroll_info.
      call method g_application->show_queue_moni.
      call method g_application->set_scroll_info.

* compare versions
    when 'SEQUENCE'.
      call method g_application->get_scroll_info.
      call method g_application->show_sequence_moni.
      call method g_application->set_scroll_info.

* get history
    when 'HIST'.
      call method g_application->get_scroll_info.
      call method g_application->history.
      call method g_application->set_scroll_info.

* get error information
    when 'GETERROR'.
*      call method g_application->get_scroll_info.
      call method g_application->get_error.
*      call method g_application->set_scroll_info.

* all versions
    when 'ALLVERS'.
      call method g_application->get_scroll_info.
      call method g_application->get_all_rows.
      call method g_application->set_scroll_info.

* no versions
    when 'NOVERS'.
      call method g_application->get_scroll_info.
      call method g_application->no_vers.
      call method g_application->set_scroll_info.

* restart
    when 'RESTART'.
      call method g_application->get_scroll_info.
      call method g_application->restart.
      call method g_application->set_scroll_info.

* accept
    when 'ACCEPT'.
      call method g_application->get_scroll_info.
      call method g_application->accept.
      call method g_application->set_scroll_info.

* accept
    when 'TERMINATE'.
      call method g_application->get_scroll_info.
      call method g_application->terminate.
      call method g_application->set_scroll_info.

* display information
    when 'INFO'.
      call function 'DSYS_SHOW_FOR_F1HELP'
        exporting
          application      = 'SO70'
          dokclass         = 'TX'
          doklangu         = sy-langu
          dokname          = display_docu
        exceptions
          class_unknown    = 1
          object_not_found = 2
          others           = 3.

      if sy-subrc <> 0.
        message e067(xms_adm).
      endif.

** check the status (new)
*    WHEN 'CHECK2'.
*      CALL METHOD g_application->get_scroll_info.
*      CALL METHOD g_application->check_list2( all_entries = '0' ).
*      CALL METHOD g_application->build_list.
*      CALL METHOD g_application->display_list.
*      CALL METHOD g_application->refresh.
*      CALL METHOD g_application->set_scroll_info.

* check the status
    when 'CHECK'.
      call method g_application->get_scroll_info.
      call method g_application->check_list2( all_entries = '1' ).
*      CALL METHOD g_application->check_list2( all_entries = '0' ).
*     CALL METHOD g_application->display_list.
      call method g_application->refresh.
      call method g_application->set_scroll_info.

* display legend table
    when 'LGND'.
      call method g_application->show_legend( ).

* display childs and acknowledgements
    when 'CHILDS'.
      call method g_application->get_scroll_info.
      call method g_application->display_childs.
      call method g_application->set_scroll_info.
    when 'EXTR'.
      call method g_application->get_scroll_info.
      call method g_application->show_lms_extr.
      call method g_application->set_scroll_info.
    when 'EVINF'.
      call method g_application->get_scroll_info.
      call method g_application->get_event_info.
      call method g_application->set_scroll_info.
    when others.

  endcase.

* CAUTION: clear ok code!
  clear ok_code.

endmodule.                             " PAI_100  INPUT

*&---------------------------------------------------------------------*
*&      Module  USER_COMMAND_0200  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
module user_command_0200 input.

  case ok_code.

* go back - leave program
    when 'OKAY' or 'KILL'.
      leave to screen 0.
    when others.

  endcase.

* CAUTION: clear ok code!
  clear ok_code.

endmodule.                 " USER_COMMAND_0200  INPUT
*&---------------------------------------------------------------------*
*&      Module  USER_COMMAND_0300  INPUT
*&---------------------------------------------------------------------*
*       text
*----------------------------------------------------------------------*
module user_command_0300 input.

  case ok_code.
    when 'BACK' or '%RW' or 'KILL'.
      export g_sel_tab to memory id 'RSXMB_SEL_MSG_SEL_TAB'.
      leave to screen 0.
    when 'CANC'.
    when others.
  endcase.

  clear ok_code.

endmodule.                 " USER_COMMAND_0300  INPUT
