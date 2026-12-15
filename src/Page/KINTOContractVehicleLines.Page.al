page 50331 "KINTO Contract Vehicle Lines"
{
    Caption = 'Vehicles';
    PageType = ListPart;
    SourceTable = "KINTO Contract Vehicle Line";
    SourceTableTemporary = false;
    ApplicationArea = All;
    UsageCategory = Lists;
    Editable = true;
    InsertAllowed = true;
    DeleteAllowed = true;

    // Subpagina da ficha do contrato: lista os veiculos do contrato.
    // Antes de 1.2.1.5 o contrato tinha UM veiculo na propria cabeca;
    // a partir daqui ele tem N linhas, cada uma com a sua vigencia —
    // como exige D4 RN-033 (contrato individual por placa).

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Vehicle No."; Rec."Vehicle No.")
                {
                    ApplicationArea = All;
                }
                field("License Plate"; Rec."License Plate")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Model Description"; Rec."Model Description")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Start Date"; Rec."Start Date")
                {
                    ApplicationArea = All;
                }
                field("Original End Date"; Rec."Original End Date")
                {
                    ApplicationArea = All;
                }
                field("Current End Date"; Rec."Current End Date")
                {
                    ApplicationArea = All;
                }
                field("Line Status"; Rec."Line Status")
                {
                    ApplicationArea = All;
                }
                field("Month. Fee"; Rec."Total Monthly Fee")
                {
                    ApplicationArea = All;
                }
                field("Mileage"; Rec."Monthly Mileage (km)")
                {
                    ApplicationArea = All;
                }
                field("Ext."; Rec."Extension Count")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Contract Item No."; Rec."Contract Item No.")
                {
                    ApplicationArea = All;
                }
                field("Monthly Rent"; Rec."Monthly Rent")
                {
                    ApplicationArea = All;
                }
                field("Cost Center Code"; Rec."Cost Center Code")
                {
                    ApplicationArea = All;
                }
                field("Retention Fee Indicated"; Rec."Retention Fee Indicated")
                {
                    ApplicationArea = All;
                }
                field("Termination Date"; Rec."Termination Date")
                {
                    ApplicationArea = All;
                }
                field("Termination Type"; Rec."Termination Type")
                {
                    ApplicationArea = All;
                }
                field("Extended With Penalty"; Rec."Extended With Penalty")
                {
                    ApplicationArea = All;
                }
                field("Vehicle Provenance"; Rec."Vehicle Provenance")
                {
                    ApplicationArea = All;
                }
                field("Negotiation Type"; Rec."Negotiation Type")
                {
                    ApplicationArea = All;
                }
            }
            group(Driver)
            {
                Caption = 'Driver and registration';
                field("Driver Name"; Rec."Driver Name")
                {
                    ApplicationArea = All;
                }
                field("Driver Email"; Rec."Driver Email")
                {
                    ApplicationArea = All;
                }
                field("Registration UF"; Rec."Registration UF")
                {
                    ApplicationArea = All;
                }
                field(Armored; Rec.Armored)
                {
                    ApplicationArea = All;
                }
                field(Tracker; Rec.Tracker)
                {
                    ApplicationArea = All;
                }
                field("Branch CNPJ"; Rec."Branch CNPJ")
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
            action(ActivateLine)
            {
                Caption = 'Activate';
                ApplicationArea = All;
                Image = Approve;
                trigger OnAction()
                var
                    Mgt: Codeunit "KINTO Contract Vehicle Mgt";
                begin
                    if Rec."Line Status" = Rec."Line Status"::Active then begin
                        Message(AlreadyActiveMsg, Rec."Vehicle No.");
                        exit;
                    end;
                    Mgt.ActivateLine(Rec);
                    CurrPage.Update(false);
                end;
            }
            action(ExtendLine)
            {
                Caption = 'Extend';
                ApplicationArea = All;
                Image = Calendar;
                trigger OnAction()
                var
                    Mgt: Codeunit "KINTO Contract Vehicle Mgt";
                    NewDate: Date;
                    WithPenalty: Boolean;
                begin
                    NewDate := Rec."Current End Date";
                    if not EvaluateDate(NewDate) then
                        exit;
                    WithPenalty := Confirm(RetentionPenaltyQst, false);
                    Mgt.ExtendLine(Rec, NewDate, WithPenalty);
                    CurrPage.Update(false);
                end;
            }
            action(TerminateLine)
            {
                Caption = 'Terminate';
                ApplicationArea = All;
                Image = Cancel;
                trigger OnAction()
                var
                    Mgt: Codeunit "KINTO Contract Vehicle Mgt";
                begin
                    if Confirm(TerminateQst, false) then begin
                        Mgt.TerminateLine(Rec, Today, Rec."Termination Type");
                        CurrPage.Update(false);
                    end;
                end;
            }
        }
    }

    var
        AlreadyActiveMsg: Label 'Vehicle %1 is already active in this contract.';
        RetentionPenaltyQst: Label 'Extend indicating retention penalty for this vehicle?', Locked = true;
        TerminateQst: Label 'Terminate this vehicle contract?', Locked = true;

    local procedure EvaluateDate(var D: Date): Boolean
    begin
        if D = 0D then
            exit(false);
        exit(true);
    end;
}
