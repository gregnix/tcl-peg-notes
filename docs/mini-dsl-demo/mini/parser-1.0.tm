## -*- tcl -*-
##
## OO-based Tcl/PARAM implementation of the parsing
## expression grammar
##
##	a_pe_grammar
##
## Generated from file	unknown
##            for user  unknown
##
# # ## ### ##### ######## ############# #####################
## Requirements

package require Tcl 8.5 9
package require TclOO
package require pt::rde::oo ; # OO-based implementation of the
			      # PARAM virtual machine
			      # underlying the Tcl/PARAM code
			      # used below.

# # ## ### ##### ######## ############# #####################
##

oo::class create ::minifilter::Parser {
    # # ## ### ##### ######## #############
    ## Public API

    superclass pt::rde::oo ; # TODO - Define this class.
                             # Or can we inherit from a snit
                             # class too ?

    method parse {channel} {
	my reset $channel
	my MAIN ; # Entrypoint for the generated code.
	return [my complete]
    }

    method parset {text} {
	my reset {}
	my data $text
	my MAIN ; # Entrypoint for the generated code.
	return [my complete]
    }

    # # ## ### ###### ######## #############
    ## BEGIN of GENERATED CODE. DO NOT EDIT.

    #
    # Grammar Start Expression
    #
    
    method MAIN {} {
        my sym_Query
        return
    }
    
    #
    # value Symbol 'AndExpr'
    #
    
    method sym_AndExpr {} {
        # x
        #     (Compare)
        #     *
        #         x
        #             (WS)
        #             (AndOp)
        #             (WS)
        #             (Compare)
    
        my si:value_symbol_start AndExpr
        my sequence_11
        my si:reduce_symbol_end AndExpr
        return
    }
    
    method sequence_11 {} {
        # x
        #     (Compare)
        #     *
        #         x
        #             (WS)
        #             (AndOp)
        #             (WS)
        #             (Compare)
    
        my si:value_state_push
        my sym_Compare
        my si:valuevalue_part
        my kleene_9
        my si:value_state_merge
        return
    }
    
    method kleene_9 {} {
        # *
        #     x
        #         (WS)
        #         (AndOp)
        #         (WS)
        #         (Compare)
    
        while {1} {
            my si:void2_state_push
        my sequence_7
            my si:kleene_close
        }
        return
    }
    
    method sequence_7 {} {
        # x
        #     (WS)
        #     (AndOp)
        #     (WS)
        #     (Compare)
    
        my si:void_state_push
        my sym_WS
        my si:voidvalue_part
        my sym_AndOp
        my si:valuevalue_part
        my sym_WS
        my si:valuevalue_part
        my sym_Compare
        my si:value_state_merge
        return
    }
    
    #
    # leaf Symbol 'AndOp'
    #
    
    method sym_AndOp {} {
        # "AND"
    
        my si:void_symbol_start AndOp
        my si:next_str AND
        my si:void_leaf_symbol_end AndOp
        return
    }
    
    #
    # value Symbol 'Compare'
    #
    
    method sym_Compare {} {
        # x
        #     (Ident)
        #     (WS)
        #     (CompOp)
        #     (WS)
        #     (Value)
    
        my si:value_symbol_start Compare
        my sequence_21
        my si:reduce_symbol_end Compare
        return
    }
    
    method sequence_21 {} {
        # x
        #     (Ident)
        #     (WS)
        #     (CompOp)
        #     (WS)
        #     (Value)
    
        my si:value_state_push
        my sym_Ident
        my si:valuevalue_part
        my sym_WS
        my si:valuevalue_part
        my sym_CompOp
        my si:valuevalue_part
        my sym_WS
        my si:valuevalue_part
        my sym_Value
        my si:value_state_merge
        return
    }
    
    #
    # leaf Symbol 'CompOp'
    #
    
    method sym_CompOp {} {
        # /
        #     '='
        #     "!="
        #     "<="
        #     ">="
        #     [<>]
    
        my si:void_symbol_start CompOp
        my choice_29
        my si:void_leaf_symbol_end CompOp
        return
    }
    
    method choice_29 {} {
        # /
        #     '='
        #     "!="
        #     "<="
        #     ">="
        #     [<>]
    
        my si:void_state_push
        my si:next_char =
        my si:voidvoid_branch
        my si:next_str !=
        my si:voidvoid_branch
        my si:next_str <=
        my si:voidvoid_branch
        my si:next_str >=
        my si:voidvoid_branch
        my si:next_class <>
        my si:void_state_merge
        return
    }
    
    #
    # value Symbol 'EOF'
    #
    
    method sym_EOF {} {
        # !
        #     <dot>
    
        my si:void_symbol_start EOF
        my notahead_33
        my si:void_leaf_symbol_end EOF
        return
    }
    
    method notahead_33 {} {
        # !
        #     <dot>
    
        my i_loc_push
        my i_input_next dot
        my si:void_notahead_exit
        return
    }
    
    #
    # value Symbol 'Ident'
    #
    
    method sym_Ident {} {
        # x
        #     <alpha>
        #     *
        #         /
        #             <alnum>
        #             '_'
    
        my si:void_symbol_start Ident
        my sequence_43
        my si:void_leaf_symbol_end Ident
        return
    }
    
    method sequence_43 {} {
        # x
        #     <alpha>
        #     *
        #         /
        #             <alnum>
        #             '_'
    
        my si:void_state_push
        my si:next_alpha
        my si:voidvoid_part
        my kleene_41
        my si:void_state_merge
        return
    }
    
    method kleene_41 {} {
        # *
        #     /
        #         <alnum>
        #         '_'
    
        while {1} {
            my si:void2_state_push
        my choice_39
            my si:kleene_close
        }
        return
    }
    
    method choice_39 {} {
        # /
        #     <alnum>
        #     '_'
    
        my si:void_state_push
        my si:next_alnum
        my si:voidvoid_branch
        my si:next_char _
        my si:void_state_merge
        return
    }
    
    #
    # value Symbol 'Number'
    #
    
    method sym_Number {} {
        # +
        #     <ddigit>
    
        my si:void_symbol_start Number
        my poskleene_47
        my si:void_leaf_symbol_end Number
        return
    }
    
    method poskleene_47 {} {
        # +
        #     <ddigit>
    
        my i_loc_push
        my si:next_ddigit
        my si:kleene_abort
        while {1} {
            my si:void2_state_push
        my si:next_ddigit
            my si:kleene_close
        }
        return
    }
    
    #
    # value Symbol 'OrExpr'
    #
    
    method sym_OrExpr {} {
        # x
        #     (AndExpr)
        #     *
        #         x
        #             (WS)
        #             (OrOp)
        #             (WS)
        #             (AndExpr)
    
        my si:value_symbol_start OrExpr
        my sequence_59
        my si:reduce_symbol_end OrExpr
        return
    }
    
    method sequence_59 {} {
        # x
        #     (AndExpr)
        #     *
        #         x
        #             (WS)
        #             (OrOp)
        #             (WS)
        #             (AndExpr)
    
        my si:value_state_push
        my sym_AndExpr
        my si:valuevalue_part
        my kleene_57
        my si:value_state_merge
        return
    }
    
    method kleene_57 {} {
        # *
        #     x
        #         (WS)
        #         (OrOp)
        #         (WS)
        #         (AndExpr)
    
        while {1} {
            my si:void2_state_push
        my sequence_55
            my si:kleene_close
        }
        return
    }
    
    method sequence_55 {} {
        # x
        #     (WS)
        #     (OrOp)
        #     (WS)
        #     (AndExpr)
    
        my si:void_state_push
        my sym_WS
        my si:voidvalue_part
        my sym_OrOp
        my si:valuevalue_part
        my sym_WS
        my si:valuevalue_part
        my sym_AndExpr
        my si:value_state_merge
        return
    }
    
    #
    # leaf Symbol 'OrOp'
    #
    
    method sym_OrOp {} {
        # "OR"
    
        my si:void_symbol_start OrOp
        my si:next_str OR
        my si:void_leaf_symbol_end OrOp
        return
    }
    
    #
    # value Symbol 'Query'
    #
    
    method sym_Query {} {
        # x
        #     (OrExpr)
        #     (WS)
        #     (EOF)
    
        my si:value_symbol_start Query
        my sequence_67
        my si:reduce_symbol_end Query
        return
    }
    
    method sequence_67 {} {
        # x
        #     (OrExpr)
        #     (WS)
        #     (EOF)
    
        my si:value_state_push
        my sym_OrExpr
        my si:valuevalue_part
        my sym_WS
        my si:valuevalue_part
        my sym_EOF
        my si:value_state_merge
        return
    }
    
    #
    # value Symbol 'String'
    #
    
    method sym_String {} {
        # x
        #     '\"'
        #     *
        #         x
        #             !
        #                 '\"'
        #             <dot>
        #     '\"'
    
        my si:void_symbol_start String
        my sequence_80
        my si:void_leaf_symbol_end String
        return
    }
    
    method sequence_80 {} {
        # x
        #     '\"'
        #     *
        #         x
        #             !
        #                 '\"'
        #             <dot>
        #     '\"'
    
        my si:void_state_push
        my si:next_char \42
        my si:voidvoid_part
        my kleene_77
        my si:voidvoid_part
        my si:next_char \42
        my si:void_state_merge
        return
    }
    
    method kleene_77 {} {
        # *
        #     x
        #         !
        #             '\"'
        #         <dot>
    
        while {1} {
            my si:void2_state_push
        my sequence_75
            my si:kleene_close
        }
        return
    }
    
    method sequence_75 {} {
        # x
        #     !
        #         '\"'
        #     <dot>
    
        my si:void_state_push
        my notahead_72
        my si:voidvoid_part
        my i_input_next dot
        my si:void_state_merge
        return
    }
    
    method notahead_72 {} {
        # !
        #     '\"'
    
        my i_loc_push
        my si:next_char \42
        my si:void_notahead_exit
        return
    }
    
    #
    # value Symbol 'Value'
    #
    
    method sym_Value {} {
        # /
        #     (String)
        #     (Number)
    
        my si:value_symbol_start Value
        my choice_85
        my si:reduce_symbol_end Value
        return
    }
    
    method choice_85 {} {
        # /
        #     (String)
        #     (Number)
    
        my si:value_state_push
        my sym_String
        my si:valuevalue_branch
        my sym_Number
        my si:value_state_merge
        return
    }
    
    #
    # void Symbol 'WS'
    #
    
    method sym_WS {} {
        # *
        #     <space>
    
        my si:void_void_symbol_start WS
        my kleene_89
        my si:void_clear_symbol_end WS
        return
    }
    
    method kleene_89 {} {
        # *
        #     <space>
    
        while {1} {
            my si:void2_state_push
        my si:next_space
            my si:kleene_close
        }
        return
    }
    
    ## END of GENERATED CODE. DO NOT EDIT.
    # # ## ### ###### ######## #############
}

# # ## ### ##### ######## ############# #####################
## Ready

package provide minifilter::parser 1.0
return
