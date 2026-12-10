page 50334 "KINTO Contract Migration List"
{
    Caption = 'Contracts Pending Vehicle Line';
    PageType = List;
    SourceTable = "KINTO Vehicle Contract";
    SourceTableTemporary = false;
    ApplicationArea = All;
    UsageCategory = Lists;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    // Lista de contratos que ainda NAO tem linha de veiculo — os que a
    // migracao vai converter. Serve para conferir antes e depois de rodar.

    layout
    {
        area(Content)
        {
            repeater(Contracts)
            {
                field("Contract No."; Rec."Contract No.") { ApplicationArea = All; }
                field("Customer No."; Rec."Customer No.") { ApplicationArea = All; }
                field("Customer Name"; Rec."Customer Name") { ApplicationArea = All; }
                field(Status; Rec.Status) { ApplicationArea = All; }
                field("Vehicle Line Count"; Rec."Vehicle Line Count") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Reset();
        Rec.SetRange("Vehicle Line Count", 0);   // só os ainda não migrados
    end;
}
