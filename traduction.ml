open Ast
open Semantique

let tabletype = Hashtbl.create 10

let tradconst b =
  if b then 
    "const"
  else
    ""

let tradop o =
  match o with
    | Addition -> " + "
    | Soustraction -> " - "
    | Multiplication -> " * "
    | Division -> " / "

let rec tradcalc c =
  match c with
    | Nombre(n) -> string_of_int n
    | Flottant(f) -> string_of_float f
    | Id(id) -> id
    | Operation(c1, o, c2) -> "(" ^ tradcalc c1 ^ tradop o ^ tradcalc c2 ^ ")"

let tradexpr e =
  match e with
    | Calcul(c) -> tradcalc c
    | Lire (id) -> "analogRead(" ^ id ^ ")" 
    | Texte (s) -> "\"" ^ s ^ "\""


let tradduree e u =
  match u with
    | Ms -> tradexpr e
    | S -> "(" ^ tradexpr e ^ ") * 1000"
    | _ -> failwith "une durée doit être en s ou en ms"

let tradtype t = 
  match t with 
    | TypeEntier -> "int "
    | TypeFlottant -> "float "
    | TypeTexte -> "String "

let tradtypecomp t =
  match t with
  | Temperature -> "??? "
  | Led -> "???"

let tradmode t =
  match t with
  | Temperature -> "INPUT"
  | Led -> "OUTPUT"

let tradtypetrans t =
  match t with
  | Wifi -> "WiFiUDP "
  | Bluetooth -> "BluetoothSerial "

let tradparamtrans t i l =
  match t, l with
  | Wifi, [nom; mdp] -> "const char* " ^ i ^ "_nom = " ^ tradexpr nom ^ ";\n"
                      ^ "const char* " ^ i ^ "_mdp = " ^ tradexpr mdp ^ ";\n"
  | Bluetooth, [nom] -> "String " ^ i ^ "_nom = " ^ tradexpr nom ^ ";\n"
  | _ -> failwith ("mauvais nombre de paramètres pour " ^ i)

let traddecl decl =
  match decl with
    | DeclVar(b,t,i,e) -> tradconst b ^ tradtype t ^ i ^ " = " ^ tradexpr e ^ ";\n"
    | DeclComp(t,i,e) -> Hashtbl.add tabletype i (if t = Led then "Led" else "Temperature");
                         tradtypecomp t ^ i ^ " = " ^ tradexpr e ^ ";\n"
                         ^ "pinMode(" ^ i ^ ", " ^ tradmode t ^ ");\n"
    | DeclTransmission(t,i,l) -> Hashtbl.add tabletype i (if t = Wifi then "Wifi" else "Bluetooth");
                                 tradtypetrans t ^ i ^ ";\n" ^ tradparamtrans t i l

let tradact a =
  match a with
    | Allumer(i) -> "ligne pour allumer"
    | Envoyer (e,i) -> "Ligne pour envoyer"
    | Eteindre(i) -> "Ligne pour éteindre"
    | Clignoter(i,e,u) -> "Ligne pour clignoter"
    |Pause(e,i) -> "Sleep"

let tradverif v =
  match v with
    | Egal -> " == "
    | Sup -> " > "
    | SupEgal -> " >= "
    | Inf -> " < "
    | InfEgal -> " <= "
    | Different -> " != "

let tradlog o =
  match o with
    | Et -> " && "
    | Ou -> " || "

let rec tradbool b =
  match b with
    | Vrai -> "true"
    | Faux -> "false"
    | Comparaison(e1, v, e2) -> tradexpr e1 ^ tradverif v ^ tradexpr e2
    | Logique(b1, o, b2) -> "(" ^ tradbool b1 ^ tradlog o ^ tradbool b2 ^ ")"
    | Non(b1) -> "!(" ^ tradbool b1 ^ ")"

let rec traditer i =
  match i with
    | Pour(id, a, b, l) -> "for (int " ^ id ^ " = " ^ tradexpr a ^ "; " ^ id ^ " <= " ^ tradexpr b ^ "; " ^ id ^ "++) {\n"
                           ^ tradl l ^ "}\n"
    | Toutes(e, u, l) -> "while (true) {\n" ^ tradl l ^ "delay(" ^ tradduree e u ^ ");\n" ^ "}\n"

and tradcond c =
  match c with
    | Si(b, l1, []) -> "if (" ^ tradbool b ^ ") {\n" ^ tradl l1 ^ "}\n"
    | Si(b, l1, l2) -> "if (" ^ tradbool b ^ ") {\n" ^ tradl l1 ^ "} else {\n" ^ tradl l2 ^ "}\n"

and tradel p =
  match p with
   | Declaration(decl) -> traddecl decl
   | Action(a)-> tradact a
   | Iteration(i)-> traditer i
   | Conditionnel(c) -> tradcond c
    

and tradl l = 
  let rec aux l proc = 
    match l with
      | [] -> proc
      | p::q -> let ph = tradel p in 
                ph ^ aux q ( proc)
  in aux l ""

let traduction programme =
    match programme with 
      | Budget(a,u1,u2), l -> tradl l
      | _ -> failwith "le programme n'est pas conforme"

let entete =
  "// Code généré par enerML\n"
  ^ "#include <WiFi.h>\n"
  ^ "#include <WiFiUdp.h>\n"
  ^ "#include <BluetoothSerial.h>\n\n"

let traduction programme =
    match programme with
      | Budget(a,u1,u2), l -> entete ^ "void setup() {\n" ^ tradl l ^ "}\n\n" ^ "void loop() {\n}\n"
      | _ -> failwith "le programme n'est pas conforme"
