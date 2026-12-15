page 50341 "KINTO Master Contract List"
{
    Caption = 'Master Contracts';
    PageType = List;
    SourceTable = "KINTO Master Contract";
    ApplicationArea = All;
    UsageCategory = Lists;
    CardPageId = "KINTO Master Contract Card";

    layout
    {
        area(Content)
        {
            repeater(Group)
            {
                field("Master No."; Rec."Master No.") { ApplicationArea = All; }
                field("Customer No."; Rec."Customer No.") { ApplicationArea = All; }
                field("Customer Name"; Rec."Customer Name") { ApplicationArea = All; }
                field("Product Segment"; Rec."Product Segment") { ApplicationArea = All; }
                field(Status; Rec.Status) { ApplicationArea = All; }
                field("Valid From"; Rec."Valid From") { ApplicationArea = All; }
                field("Valid To"; Rec."Valid To") { ApplicationArea = All; }
                field(Signed; Rec.Signed) { ApplicationArea = All; }
                field("Current Version No."; Rec."Current Version No.") { ApplicationArea = All; }
                field("Contract Count"; Rec."Contract Count") { ApplicationArea = All; }
            }
        }
    }
}
