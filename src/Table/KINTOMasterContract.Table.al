table 50340 "KINTO Master Contract"
{
    Caption = 'Master Contract';
    DataClassification = CustomerContent;

    // D4 §49 / PP-03 — instrumento contratual do cliente.
    //
    // "linked to a single master number per customer that does not change
    // during the customer lifecycle, with versions when the terms and
    // conditions are updated. A customer may hold more than one master
    // contract when the products have different terms."
    //
    // A cadeia completa do KIN003:
    //   Master Contract (este)  -> o instrumento assinado, por cliente
    //   Contract Version        -> as versoes dos termos (taxa KINTO muda)
    //   Contract Document       -> o contrato do veiculo (KINTO Vehicle Contract)
    //   Post-Sales              -> extensao, renegociacao, renovacao

    fields
    {
        field(1; "Master No."; Code[20]) { Caption = 'Master No.'; }
        field(2; "Customer No."; Code[20])
        {
            Caption = 'Customer No.';
            TableRelation = Customer."No.";
            NotBlank = true;
        }
        field(3; "Customer Name"; Text[100])
        {
            Caption = 'Customer Name';
            FieldClass = FlowField;
            CalcFormula = lookup(Customer.Name where("No." = field("Customer No.")));
        }
        field(4; "Product Segment"; Code[20]) { Caption = 'Product Segment'; }
        field(5; "Current Version No."; Integer) { Caption = 'Current Version No.'; }
        field(6; "Valid From"; Date) { Caption = 'Valid From'; }
        field(7; "Valid To"; Date) { Caption = 'Valid To'; }
        field(8; Status; Enum "KINTO Master Status") { Caption = 'Status'; }
        field(9; "Country Code"; Code[10]) { Caption = 'Country Code'; }
        field(10; "Currency Code"; Code[10]) { Caption = 'Currency Code'; }
        field(11; Signed; Boolean) { Caption = 'Signed'; }
        field(12; "Signature Date"; Date) { Caption = 'Signature Date'; }
        field(13; "Signed By"; Text[100]) { Caption = 'Signed By'; }
        field(14; "Template Code"; Code[20])
        {
            Caption = 'Template Code';
            // D4: templates por segmento de produto
        }
        field(15; "Contract Count"; Integer)
        {
            Caption = 'Contracts';
            FieldClass = FlowField;
            CalcFormula = count("KINTO Vehicle Contract" where("Master No." = field("Master No.")));
        }
        field(16; "No. Series"; Code[20]) { Caption = 'No. Series'; }
        field(17; "Created By"; Code[50]) { Caption = 'Created By'; }
        field(18; "Created DateTime"; DateTime) { Caption = 'Created DateTime'; }
        field(19; "Notes"; Text[2048]) { Caption = 'Notes'; }
    }

    keys
    {
        key(PK; "Master No.") { Clustered = true; }
        key(Idx1; "Customer No.", "Status") { }
        key(Idx2; "Valid To") { }
    }

    fieldgroups
    {
        fieldgroup(DropDown; "Master No.", "Customer No.", "Customer Name", "Status")
        {
        }
    }

    trigger OnInsert()
    var
        NoSeries: Codeunit "No. Series";
        CountrySetup: Record "KINTO Country Setup";
    begin
        "Created By" := UserId;
        "Created DateTime" := CurrentDateTime;
        if "Master No." = '' then begin
            if "No. Series" = '' then
                "No. Series" := CountrySetup.GetDefaultSeries('Contract Series', 'KINTO-CONTR');
            "Master No." := NoSeries.GetNextNo("No. Series", WorkDate(), true);
        end;
    end;

    trigger OnModify()
    begin
        if Status = Status::Active then begin
            if not Signed then
                Error(NotSignedErr, "Master No.");
            if "Signature Date" = 0D then
                "Signature Date" := WorkDate();
        end;
    end;

    procedure CreateVersion(Reason: Text[250]): Integer
    var
        Version: Record "KINTO Master Contract Version";
    begin
        "Current Version No." += 1;
        Version.Init();
        Version."Master No." := "Master No.";
        Version."Version No." := "Current Version No.";
        Version."Valid From" := WorkDate();
        Version.Reason := CopyStr(Reason, 1, 250);
        Version.Insert(true);
        Modify(true);
        exit("Current Version No.");
    end;

    /// <summary>
    /// Contratos (por veiculo) que penduram neste master e estao vivos.
    /// </summary>
    procedure CountLiveContracts(): Integer
    var
        Contract: Record "KINTO Vehicle Contract";
    begin
        Contract.SetRange("Master No.", "Master No.");
        Contract.SetFilter(Status, '%1|%2', Contract.Status::Active, Contract.Status::Extended);
        exit(Contract.Count());
    end;

    var
        NotSignedErr: Label 'Master contract %1 cannot be active without the signature registered.';
}
