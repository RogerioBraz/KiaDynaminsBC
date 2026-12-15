page 50337 "KINTO Contract Items"
{
    Caption = 'Items';
    PageType = ListPart;
    SourceTable = "KINTO Contract Item";
    ApplicationArea = All;
    UsageCategory = Lists;
    Editable = true;
    InsertAllowed = true;
    DeleteAllowed = true;

    // Subpagina da ficha do contrato: os ITENS do contrato (3o nivel do 2Z).
    // Cada item agrupa veiculos por modelo/cor e tem a sua quantidade e
    // o seu valor mensal. Um contrato grande tem varios itens.

    layout
    {
        area(Content)
        {
            repeater(Items)
            {
                field("Item No."; Rec."Item No.")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Model Description"; Rec."Model Description")
                {
                    ApplicationArea = All;
                }
                field(Color; Rec.Color)
                {
                    ApplicationArea = All;
                }
                field(Segment; Rec.Segment)
                {
                    ApplicationArea = All;
                }
                field(Quantity; Rec.Quantity)
                {
                    ApplicationArea = All;
                }
                field("Qty Active"; Rec."Qty Active")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Qty Returned"; Rec."Qty Returned")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Monthly Fee"; Rec."Monthly Fee")
                {
                    ApplicationArea = All;
                }
                field("Item Active"; Rec."Item Active")
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowVehicles)
            {
                Caption = 'Vehicles of this item';
                ApplicationArea = All;
                Image = List;
                trigger OnAction()
                var
                    Line: Record "KINTO Contract Vehicle Line";
                    ItemLine: Page "KINTO Contract Vehicle Lines";
                begin
                    Line.SetRange("Contract No.", Rec."Contract No.");
                    Line.SetRange("Contract Item No.", Rec."Item No.");
                    Page.Run(Page::"KINTO Contract Vehicle Lines", Line);
                end;
            }
        }
    }
}
