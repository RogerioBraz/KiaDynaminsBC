page 50343 "KINTO Master Contracts Part"
{
    Caption = 'Contracts';
    PageType = ListPart;
    SourceTable = "KINTO Vehicle Contract";
    ApplicationArea = All;

    // Contractor por veiculo que penduram neste master.
    // ListPart proprio porque part() exige ListPart e a lista geral
    // (50301) e PageType = List — usa-la aqui quebraria numa versao futura.

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Contract No."; Rec."Contract No.") { ApplicationArea = All; }
                field(Status; Rec.Status) { ApplicationArea = All; }
                field("Customer No."; Rec."Customer No.") { ApplicationArea = All; }
                field("Vehicle Line Count"; Rec."Vehicle Line Count") { ApplicationArea = All; }
                field("Master Version No."; Rec."Master Version No.") { ApplicationArea = All; }
            }
        }
    }
}
