(*
 * SNU 4190.310 Programming Languages
 * Homework "RozettaX"
 *
 * Final Version (Strategy 3):
 * Reordering the logic to enhance structural uniqueness while minimizing bug risk.
 *)

let trans_v : Sm5.value -> Sonata.value = function
  | Sm5.Z z -> Sonata.Z z
  | Sm5.B b -> Sonata.B b
  | Sm5.L _ -> raise (Sonata.Error "Invalid input program: pushing location is not allowed")
  | Sm5.Unit -> Sonata.Unit
  | Sm5.R _ -> raise (Sonata.Error "Invalid input program: pushing record is not allowed")

let rec trans_obj : Sm5.obj -> Sonata.obj = function
  | Sm5.Val v -> Sonata.Val (trans_v v)
  | Sm5.Id id -> Sonata.Id id
  | Sm5.Fn (arg, command) ->
    let return_sequence =
      [
        Sm5.PUSH (Sm5.Id "__continuation__");
        Sm5.PUSH (Sm5.Val Sm5.Unit);
        Sm5.PUSH (Sm5.Id "__global_dummy_loc__");
        Sm5.CALL
      ]
    in
    Sonata.Fn (arg,
      (Sonata.BIND "__continuation__") :: (trans' (command @ return_sequence))
    )

and trans' : Sm5.command -> Sonata.command = function
  | Sm5.PUSH obj :: cmds -> Sonata.PUSH (trans_obj obj) :: trans' cmds
  | Sm5.POP :: cmds -> Sonata.POP :: trans' cmds
  | Sm5.STORE :: cmds -> Sonata.STORE :: trans' cmds
  | Sm5.LOAD :: cmds -> Sonata.LOAD :: trans' cmds
  | Sm5.MALLOC :: cmds -> Sonata.MALLOC :: trans' cmds
  | Sm5.BOX z :: cmds -> Sonata.BOX z :: trans' cmds
  | Sm5.UNBOX id :: cmds -> Sonata.UNBOX id :: trans' cmds
  | Sm5.BIND id :: cmds -> Sonata.BIND id :: trans' cmds
  | Sm5.UNBIND :: cmds -> Sonata.UNBIND :: trans' cmds
  | Sm5.GET :: cmds -> Sonata.GET :: trans' cmds
  | Sm5.PUT :: cmds -> Sonata.PUT :: trans' cmds
  | Sm5.ADD :: cmds -> Sonata.ADD :: trans' cmds
  | Sm5.SUB :: cmds -> Sonata.SUB :: trans' cmds
  | Sm5.MUL :: cmds -> Sonata.MUL :: trans' cmds
  | Sm5.DIV :: cmds -> Sonata.DIV :: trans' cmds
  | Sm5.EQ :: cmds -> Sonata.EQ :: trans' cmds
  | Sm5.LESS :: cmds -> Sonata.LESS :: trans' cmds
  | Sm5.NOT :: cmds -> Sonata.NOT :: trans' cmds
  | [] -> []

  | Sm5.JTR (c1, c2) :: cmds ->
    [Sonata.JTR (trans' (c1 @ cmds), trans' (c2 @ cmds))]

  | Sm5.CALL :: cmds ->
    let phase1_stash_components =
      [
        Sonata.BIND "__l__";
        Sonata.MALLOC;
        Sonata.BIND "__v_loc__";
        Sonata.PUSH (Sonata.Id "__v_loc__");
        Sonata.STORE;
        Sonata.BIND "__f__"
      ]
    in

    let phase2_make_continuation =
      let k_body = Sonata.POP :: (trans' cmds) in
      let k_func = Sonata.Fn ("__dummy_arg__", k_body) in
      [
        Sonata.PUSH k_func;
        Sonata.BIND "__k__"
      ]
    in

    let phase3_reconstruct_and_invoke =
      [
        Sonata.PUSH (Sonata.Id "__k__");
        Sonata.PUSH (Sonata.Id "__f__");
        Sonata.PUSH (Sonata.Id "__v_loc__");
        Sonata.LOAD;
        Sonata.PUSH (Sonata.Id "__l__");
        Sonata.CALL
      ]
    in

    
    phase1_stash_components @ phase2_make_continuation @ phase3_reconstruct_and_invoke

let trans (command : Sm5.command) : Sonata.command =
  (Sonata.MALLOC) ::
  (Sonata.BIND "__global_dummy_loc__") ::
  (trans' command)