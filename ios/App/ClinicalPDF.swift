import SwiftUI
import UIKit
import PDFKit

// Native, searchable A4 PDF. Synthetic research material only.
enum ClinicalPDF {
    static func make(_ report: SavedReport) throws -> URL {
        let size = CGSize(width:595.28,height:841.89)
        let navy = UIColor(red:0.035,green:0.16,blue:0.30,alpha:1)
        let blue = UIColor(red:0.02,green:0.36,blue:0.63,alpha:1)
        let muted = UIColor(red:0.27,green:0.34,blue:0.43,alpha:1)
        let pale = UIColor(red:0.94,green:0.97,blue:0.99,alpha:1)
        let r=report.result, d=r.details
        let defaults=UserDefaults.standard
        let institution=defaults.string(forKey:"institution") ?? ""
        let clinician=defaults.string(forKey:"clinicianName") ?? ""
        let role=defaults.string(forKey:"clinicianRole") ?? ""
        let clinicianID=defaults.string(forKey:"clinicianID") ?? ""
        let statusColor:UIColor = r.kind=="danger" ? UIColor(red:0.88,green:0.28,blue:0.27,alpha:1) : r.kind=="ok" ? UIColor(red:0.06,green:0.62,blue:0.49,alpha:1) : r.kind=="warn" ? UIColor(red:0.85,green:0.52,blue:0.08,alpha:1) : UIColor(red:0.40,green:0.45,blue:0.52,alpha:1)
        let sky = UIColor(red:0.055,green:0.498,blue:0.722,alpha:1)
        let root=(try JSONSerialization.jsonObject(with:Data(report.json.utf8))) as? [String:Any] ?? [:]
        let input=root["input"] as? [String:Any] ?? [:]
        let fmt=UIGraphicsPDFRendererFormat()
        fmt.documentInfo=[kCGPDFContextTitle as String:"EchoIndication | Referral assessment",kCGPDFContextAuthor as String:"EchoIndication",kCGPDFContextSubject as String:"Unsigned synthetic research decision support"]
        let renderer=UIGraphicsPDFRenderer(bounds:CGRect(origin:.zero,size:size),format:fmt)
        let data=renderer.pdfData { ctx in
            let margin:CGFloat=40, width=size.width-80, bottom=size.height-57
            var y:CGFloat=0, page=0
            func attrs(_ font:UIFont,_ color:UIColor)->[NSAttributedString.Key:Any] {
                let p=NSMutableParagraphStyle();p.lineSpacing=3;p.lineBreakMode = .byWordWrapping
                return [.font:font,.foregroundColor:color,.paragraphStyle:p]
            }
            func height(_ str:String,_ a:[NSAttributedString.Key:Any],_ w:CGFloat)->CGFloat {
                ceil((str as NSString).boundingRect(with:CGSize(width:w,height:100000),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:a,context:nil).height)+2
            }
            func draw(_ str:String,_ a:[NSAttributedString.Key:Any],_ x:CGFloat,_ yy:CGFloat,_ w:CGFloat,_ h:CGFloat){
                (str as NSString).draw(with:CGRect(x:x,y:yy,width:w,height:h),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:a,context:nil)
            }
            func pageStart(){
                ctx.beginPage();page+=1
                navy.setFill();ctx.cgContext.fill(CGRect(x:0,y:0,width:size.width,height:76))
                sky.setFill();ctx.cgContext.fill(CGRect(x:0,y:76,width:size.width,height:3))
                draw("EchoIndication",attrs(.systemFont(ofSize:22,weight:.bold),.white),margin,19,width*0.6,29)
                draw("CLINICAL REFERRAL ASSESSMENT  /  RESEARCH EDITION",attrs(.systemFont(ofSize:9,weight:.medium),.white),margin,49,width*0.62,16)
                if !institution.isEmpty{
                    let ia=attrs(.systemFont(ofSize:9.5,weight:.semibold),.white);let p=NSMutableParagraphStyle();p.alignment = .right
                    var ra=ia;ra[.paragraphStyle]=p
                    draw(institution,ra,margin+width*0.55,24,width*0.45,40)
                }
                muted.setStroke();ctx.cgContext.setLineWidth(0.5);ctx.cgContext.move(to:CGPoint(x:margin,y:size.height-43));ctx.cgContext.addLine(to:CGPoint(x:size.width-margin,y:size.height-43));ctx.cgContext.strokePath()
                draw("UNSIGNED • SYNTHETIC DATA ONLY • NOT FOR PATIENT CARE",attrs(.systemFont(ofSize:8,weight:.semibold),muted),margin,size.height-34,width-40,14)
                draw("0\(page)",attrs(.monospacedDigitSystemFont(ofSize:9,weight:.medium),muted),size.width-margin-23,size.height-34,23,14)
                y=96
            }
            func ensure(_ h:CGFloat){if y+h>bottom {pageStart()}}
            // Fit words into each page; character fallback for an unusually long token.
            func paragraph(_ str:String,font:UIFont = .systemFont(ofSize:10.5),color:UIColor = .darkGray){
                let a=attrs(font,color)
                var remaining=str.trimmingCharacters(in:.whitespacesAndNewlines)
                while !remaining.isEmpty {
                    if bottom-y<28{pageStart()}
                    let available=bottom-y
                    if height(remaining,a,width)<=available{
                        let h=height(remaining,a,width);draw(remaining,a,margin,y,width,h);y+=h+7;break
                    }
                    let chars=Array(remaining);var low=1,high=chars.count,best=0
                    while low<=high{let mid=(low+high)/2;let part=String(chars.prefix(mid));if height(part,a,width)<=available{best=mid;low=mid+1}else{high=mid-1}}
                    if best==0{pageStart();continue}
                    var cut=best
                    if best<chars.count,let split=chars.prefix(best).lastIndex(where:{$0.isWhitespace}),split>0{cut=split+1}
                    let part=String(chars.prefix(cut)).trimmingCharacters(in:.whitespacesAndNewlines)
                    let h=height(part,a,width);draw(part,a,margin,y,width,h);y+=h
                    remaining=String(chars.dropFirst(cut)).trimmingCharacters(in:.whitespacesAndNewlines)
                    if !remaining.isEmpty{pageStart()}
                }
            }
            func section(_ title:String){
                ensure(60);y+=8
                blue.setFill();ctx.cgContext.fill(CGRect(x:margin,y:y+2,width:3,height:14))
                draw(title.uppercased(),attrs(.systemFont(ofSize:10,weight:.bold),blue),margin+10,y,width-10,19);y+=22
            }
            func list(_ items:[String],empty:String){
                if items.isEmpty{paragraph(empty,color:muted)}else{for item in items{paragraph("• "+item)}}
            }
            pageStart()
            paragraph(report.title,font:.systemFont(ofSize:22,weight:.bold),color:navy)
            paragraph("Report ID: "+report.id+"\nCreated: "+ISO8601DateFormatter().string(from:report.date)+"  |  App "+appVersion+"  |  Clinical rules "+(root["ruleset_version"] as? String ?? appVersion),font:.systemFont(ofSize:9),color:muted)
            let heading=d.summary.headline, a=attrs(.systemFont(ofSize:17,weight:.bold),navy)
            let h=height(heading,a,width-28)
            ensure(h+34);pale.setFill();UIBezierPath(roundedRect:CGRect(x:margin,y:y,width:width,height:h+25),cornerRadius:9).fill()
            statusColor.setFill();UIBezierPath(roundedRect:CGRect(x:margin,y:y,width:5,height:h+25),cornerRadius:2.5).fill()
            draw(heading,a,margin+14,y+11,width-28,h);y+=h+35
            if let trigger=d.trigger{paragraph(trigger,font:.systemFont(ofSize:11,weight:.semibold),color:statusColor)}
            paragraph("Clinical classification: "+d.summary.classification,font:.systemFont(ofSize:12,weight:.semibold),color:statusColor)
            paragraph("Classification rationale: "+d.summary.classificationReason)
            paragraph("Scope: "+d.summary.scope,font:.systemFont(ofSize:9.5),color:muted)
            paragraph("Imaging indication: "+r.status,font:.systemFont(ofSize:12,weight:.semibold),color:navy)
            paragraph("Recommended modality: "+r.modality+" | "+r.adjunct)
            paragraph("Site of care: "+d.venue.status,font:.systemFont(ofSize:12,weight:.semibold),color:navy)
            paragraph("Next action: "+d.summary.action)
            section("Clinical context")
            let age=input["adult_age"] as? Int
            let ageText=age.map{String($0)} ?? "Unknown"
            paragraph("Age: "+ageText+" | Setting: "+(input["care_setting"] as? String ?? "Not documented")+" | Stability: "+(input["clinical_stability"] as? String ?? "Unknown"))
            paragraph("Prior echo: "+(input["prior_echo"] as? String ?? "Unknown")+" | ECG: "+(input["documented_ecg"] as? String ?? "Not documented"))
            section("Clinical justification")
            paragraph(r.rationale);paragraph("Priority: "+r.priority+" — "+d.priorityReason)
            section("Site of care and timing")
            paragraph(d.venue.why);list(d.venue.missing,empty:"No additional site-of-care blocker flagged by this rule.")
            paragraph(d.venue.policy,font:.systemFont(ofSize:9),color:muted)
            if let branches=d.stroke{
                section("Independent stroke imaging decisions")
                for key in ["TTE","Bubble study","TEE"]{if let b=branches[key]{
                    paragraph(key+" — "+b.status,font:.systemFont(ofSize:12,weight:.semibold),color:navy)
                    paragraph(b.why);for m in b.missing{paragraph("Clarify: "+m,color:muted)}
                }}
            }
            if let stress=d.perioperative{
                section("Separate ischemia / stress assessment");paragraph(stress.stress,font:.systemFont(ofSize:12,weight:.semibold),color:navy);paragraph(stress.stressWhy);for m in stress.stressMissing{paragraph("Clarify: "+m)}
            }
            section("Verified findings")
            list(d.confirmed,empty:"No pathway-specific facts verified.")
            if let v=input["verified_venue_fields"] as? [String:String],!v.isEmpty{
                let labels=["impact":"Admission-dependent imaging decision","discharge":"Discharge otherwise appropriate","followup":"Reliable outpatient follow-up","risk":"Time-critical concerns excluded","timing":"Clinician-confirmed timing","specialty":"Specialist confirmed safe deferral"]
                for key in ["impact","discharge","followup","risk","timing","specialty"]{if let value=v[key],!value.isEmpty{paragraph((labels[key] ?? key)+": "+value)}}
            }
            section("Documentation and missing information")
            paragraph(d.adaptive.completeness,font:.systemFont(ofSize:11,weight:.semibold),color:navy)
            list(d.adaptive.critical,empty:"No main-decision blocker flagged within the selected narrow rule.")
            for m in d.adaptive.additional{paragraph("Additional / separate question: "+m,color:muted)}
            section("Prior investigations and reassessment")
            paragraph(d.pre);paragraph(d.sequence);paragraph(d.override)
            section("Evidence and traceability")
            paragraph(d.summary.formalAUC,font:.systemFont(ofSize:9.5),color:muted)
            if let evidence=root["evidence"] as? [[String:Any]],!evidence.isEmpty{
                for (i,item) in evidence.enumerated(){
                    paragraph("\(i+1). "+(item["title"] as? String ?? "Reference")+" — "+(item["edition"] as? String ?? ""),font:.systemFont(ofSize:11,weight:.semibold),color:navy)
                    for k in ["locator","applicability","strength","mapping","url"]{if let t=item[k] as? String,!t.isEmpty{paragraph(t,font:.systemFont(ofSize:9.5),color:muted)}}
                }
            }else{paragraph("No matched clinical guideline reference for this output; independent review required.")}
            if let v=root["site_of_care_evidence"] as? [String:Any]{
                paragraph((v["title"] as? String ?? "Site-of-care reference")+" — "+(v["locator"] as? String ?? ""),font:.systemFont(ofSize:11,weight:.semibold),color:navy)
                if let u=v["url"] as? String{paragraph(u,font:.systemFont(ofSize:9.5),color:muted)}
            }
            section("Independent clinical review")
            let reviewer=clinician.isEmpty ? "___________________________________" : clinician+(role.isEmpty ? "" : ", "+role)+(clinicianID.isEmpty ? "" : " · ID "+clinicianID)
            paragraph("Reviewer / professional ID: "+reviewer+"\nFinal disposition: ______________________________________________\nOverride reason: _______________________________________________\nSignature / date: ______________________________________________")
            paragraph(medicalNotice,font:.systemFont(ofSize:9.5),color:muted)
            paragraph("This is an unsigned research draft. Device time and report identifiers are not certified. No legal approval, authenticated signature or tamper-proof record is implied.",font:.systemFont(ofSize:9.5),color:muted)
        }
        let url=FileManager.default.temporaryDirectory.appendingPathComponent("EchoIndication-\(report.id).pdf")
        try data.write(to:url,options:[.atomic])
        return url
    }
}
struct PDFReportPreview: View {
    let url:URL
    @Environment(\.dismiss) private var dismiss
    var body:some View{
        NavigationStack{
            NativePDFView(url:url).navigationTitle("Clinical report").navigationBarTitleDisplayMode(.inline)
                .toolbar{
                    ToolbarItem(placement:.cancellationAction){Button("Done"){dismiss()}}
                    ToolbarItem(placement:.primaryAction){ShareLink(item:url){Label("Share PDF",systemImage:"square.and.arrow.up")}}
                }
        }
    }
}
struct NativePDFView: UIViewRepresentable{
    let url:URL
    func makeUIView(context:Context)->PDFView{let view=PDFView();view.autoScales=true;view.displayMode = .singlePageContinuous;view.document=PDFDocument(url:url);return view}
    func updateUIView(_ view:PDFView,context:Context){}
}
