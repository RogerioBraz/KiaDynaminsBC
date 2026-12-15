page 50342 "KINTO Master Contract Versions"
{
    Caption = 'Versions';
    PageType = ListPart;
    SourceTable = "KINTO Master Contract Version";
    ApplicationArea = All;
    Editable = true;
    InsertAllowed = true;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Version No."; Rec."Version No.") { ApplicationArea = All; }
                field("Valid From"; Rec."Valid From") { ApplicationArea = All; }
                field("Valid To"; Rec."Valid To") { ApplicationArea = All; }
                field(Reason; Rec.Reason) { ApplicationArea = All; }
                field("Maintenance Fee"; Rec."Maintenance Fee") { ApplicationArea = All; }
                field("Admin Fee"; Rec."Admin Fee") { ApplicationArea = All; }
                field("Retention Fee Amount"; Rec."Retention Fee Amount") { ApplicationArea = All; }
                field("Document Reference"; Rec."Document Reference") { ApplicationArea = All; }
            }
        }
    }
}
