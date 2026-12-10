page 50201 "KINTO Vehicle Contract List"
{
    Caption = 'KINTO Vehicle Contracts';
    PageType = List;
    SourceTable = "KINTO Vehicle Contract";
    UsageCategory = Lists;
    ApplicationArea = All;
    CardPageId = "KINTO Vehicle Contract Card";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Contract No."; Rec."Contract No.") { ApplicationArea = All; }
                field(Status; Rec.Status) { ApplicationArea = All; }
                field("Customer No."; Rec."Customer No.") { ApplicationArea = All; }
                field("Customer Name"; Rec."Customer Name") { ApplicationArea = All; }
                field("Vehicle Line Count"; Rec."Vehicle Line Count") { ApplicationArea = All; }
            }
        }
    }
}