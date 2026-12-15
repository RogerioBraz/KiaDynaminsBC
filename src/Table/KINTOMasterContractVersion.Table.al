table 50341 "KINTO Master Contract Version"
{
    Caption = 'Master Contract Version';
    DataClassification = CustomerContent;

    // D4 §49 — "with versions when the terms and conditions are updated
    // (e.g. change of the KINTO maintenance fee)".
    // A versao guarda as CONDICOES vigentes; o contrato por veiculo aponta
    // para a versao que estava em vigor quando foi assinado.

    fields
    {
        field(1; "Master No."; Code[20])
        {
            Caption = 'Master No.';
            TableRelation = "KINTO Master Contract"."Master No.";
            NotBlank = true;
        }
        field(2; "Version No."; Integer) { Caption = 'Version No.'; }
        field(3; "Valid From"; Date) { Caption = 'Valid From'; }
        field(4; "Valid To"; Date) { Caption = 'Valid To'; }
        field(5; Reason; Text[250]) { Caption = 'Reason'; }
        field(6; "Maintenance Fee"; Decimal) { Caption = 'Maintenance Fee'; }
        field(7; "Admin Fee"; Decimal) { Caption = 'Admin Fee'; }
        field(8; "Retention Fee Amount"; Decimal) { Caption = 'Retention Fee Amount'; }
        field(9; "Document Reference"; Text[100]) { Caption = 'Document Reference'; }
        field(10; "Created By"; Code[50]) { Caption = 'Created By'; }
        field(11; "Created DateTime"; DateTime) { Caption = 'Created DateTime'; }
    }

    keys
    {
        key(PK; "Master No.", "Version No.") { Clustered = true; }
        key(Idx1; "Master No.", "Valid From") { }
    }

    trigger OnInsert()
    begin
        "Created By" := UserId;
        "Created DateTime" := CurrentDateTime;
        if "Version No." = 0 then
            "Version No." := NextVersionNo("Master No.");
    end;

    procedure NextVersionNo(MasterNo: Code[20]): Integer
    var
        V: Record "KINTO Master Contract Version";
    begin
        V.SetRange("Master No.", MasterNo);
        if V.FindLast() then
            exit(V."Version No." + 1);
        exit(1);
    end;
}
