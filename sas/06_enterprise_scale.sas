/* SYNTHETIC PERFORMANCE TEST ONLY. Resampled rows add no evidence.
   Run 01-03 first. Requires enough WORK disk space for 5 million rows plus indexes.
   FULLSTIMER reports actual resources only when this program runs in SAS. */
options fullstimer;
%let synthetic_rows=5000000;
data work.scale_source;
 set work.card(keep=video tagline chosedom male hh_inc havecard highest_ed easy_choice confidence);
run;
data work.synthetic_cards(keep=synthetic_id video tagline chosedom male hh_inc havecard highest_ed easy_choice confidence
                         label='SYNTHETIC: resampled performance data, not new evidence');
 call streaminit(2026);
 do synthetic_id=1 to &synthetic_rows;
  source_row=1+floor(rand('uniform')*source_n);
  set work.scale_source point=source_row nobs=source_n;
  output;
 end;
 stop;
run;
proc datasets library=work nolist;
 modify synthetic_cards;
 index create video tagline treatment=(video tagline);
quit;
/* Force index consideration for this demonstration. Compare timings before
   claiming indexes are faster: a broad filter may favor sequential reading. */
title 'SYNTHETIC indexed WHERE demonstration';
proc summary data=work.synthetic_cards(idxwhere=yes) nway;
 where video='Implemental' and tagline='No taglines';
 var chosedom;
 output out=work.synthetic_index_demo(drop=_type_) sum=chose_best;
run;

%macro synthetic_summary(by=, name=, real=, join=);
 proc summary data=work.synthetic_cards nway missing;
  class &by;
  var chosedom;
  output out=work.synthetic_kpi_&name(drop=_type_ rename=(_freq_=respondents)) sum=chose_best;
 run;
 data work.synthetic_kpi_&name;
  set work.synthetic_kpi_&name;
  choice_rate=chose_best/respondents;
  format choice_rate percent8.1;
 run;
 proc sql;
  create table work.synthetic_check_&name as
  select 'SYNTHETIC performance test only' as data_label length=40,
   a.*, b.choice_rate as real_choice_rate,
   abs(a.choice_rate-b.choice_rate) as absolute_gap,
   b.respondents as real_respondents
  from work.synthetic_kpi_&name a full join &real b on &join;
 quit;
 data _null_;
  set work.synthetic_check_&name end=last;
  retain synthetic_total 0;
  synthetic_total+respondents;
  if missing(choice_rate) or missing(real_choice_rate) or absolute_gap>0.01 then do;
   put "ERROR: SYNTHETIC rate missing or differs by more than 1 percentage point: &name..";
   abort cancel;
  end;
  if last and synthetic_total ne &synthetic_rows then do;
   put "ERROR: SYNTHETIC grouped rows do not reconcile: &name.."; abort cancel;
  end;
 run;
%mend;
%synthetic_summary(by=video tagline,name=treatment,real=work.kpi_treatment,
 join=%str(a.video=b.video and a.tagline=b.tagline));
%synthetic_summary(by=male,name=sex,real=work.kpi_sex,join=%str(a.male=b.male));
%synthetic_summary(by=hh_inc,name=income,real=work.kpi_income,join=%str(a.hh_inc=b.hh_inc));
%synthetic_summary(by=havecard,name=havecard,real=work.kpi_havecard,join=%str(a.havecard=b.havecard));
%synthetic_summary(by=highest_ed,name=education,real=work.kpi_education,join=%str(a.highest_ed=b.highest_ed));

/* Hash lookup: attach real treatment rates to the synthetic treatment summary. */
data work.synthetic_hash_check;
 if 0 then set work.kpi_treatment(keep=video tagline choice_rate rename=(choice_rate=real_choice_rate));
 if _n_=1 then do;
  declare hash reference(dataset:'work.kpi_treatment(keep=video tagline choice_rate rename=(choice_rate=real_choice_rate))');
  reference.defineKey('video','tagline');
  reference.defineData('real_choice_rate');
  reference.defineDone();
 end;
 set work.synthetic_kpi_treatment;
 call missing(real_choice_rate);
 lookup_rc=reference.find();
 absolute_gap=abs(choice_rate-real_choice_rate);
 if lookup_rc ne 0 or missing(real_choice_rate) or absolute_gap>0.01 then do;
  put 'ERROR: SYNTHETIC hash lookup or rate comparison failed.'; abort cancel;
 end;
 length data_label $40;
 data_label='SYNTHETIC performance test only';
run;
proc sql;
 create table work.synthetic_overall_check as
 select 'SYNTHETIC performance test only' as data_label length=40,
  count(*) as respondents, mean(chosedom=1) as choice_rate,
  mean(havecard=1) as card_holding_rate,
  (select mean(chosedom=1) from work.card) as real_choice_rate,
  (select mean(havecard=1) from work.card) as real_card_holding_rate
 from work.synthetic_cards;
quit;
data _null_;
 set work.synthetic_overall_check;
 if respondents ne &synthetic_rows or missing(choice_rate) or missing(card_holding_rate)
  or abs(choice_rate-real_choice_rate)>0.01
  or abs(card_holding_rate-real_card_holding_rate)>0.01 then do;
  put 'ERROR: SYNTHETIC overall count or rate checks failed.'; abort cancel;
 end;
 put 'NOTE: SYNTHETIC performance checks PASS: 5000000 rows; all compared rates within 1 percentage point.';
run;
title 'SYNTHETIC treatment comparison: no new evidence';
proc print data=work.synthetic_hash_check noobs; run;
title 'SYNTHETIC overall comparison: no new evidence';
proc print data=work.synthetic_overall_check noobs; run;
title;

/* Compare all four survey KPIs as well. Missing scores never qualify. */
proc sql;
 create table work.synthetic_survey_counts as
 select count(*) as all_n,
  sum(not missing(easy_choice) and easy_choice<=2) as low_easy_n,
  sum(not missing(confidence) and confidence<=2) as low_conf_n,
  sum(not missing(easy_choice) and easy_choice<=2 and
      not missing(confidence) and confidence<=2) as both_n,
  sum(confidence=4) as neutral_n,
  sum(not missing(easy_choice) and easy_choice>=5 and confidence=4) as high_neutral_n
 from work.synthetic_cards;
quit;
data work.synthetic_survey;
 set work.synthetic_survey_counts;
 length metric $40;
 metric='both_low_all'; numerator=both_n; denominator=all_n; link rate; output;
 metric='low_conf_given_low_easy'; numerator=both_n; denominator=low_easy_n; link rate; output;
 metric='low_easy_given_low_conf'; numerator=both_n; denominator=low_conf_n; link rate; output;
 metric='high_easy_given_neutral_conf'; numerator=high_neutral_n; denominator=neutral_n; link rate; output;
 keep metric numerator denominator share;
 stop;
 rate:
  share=.; if denominator>0 then share=numerator/denominator;
 return;
run;
proc sql;
 create table work.synthetic_survey_check as
 select 'SYNTHETIC performance test only' as data_label length=40,
  a.*, b.share as real_share, abs(a.share-b.share) as absolute_gap
 from work.synthetic_survey a full join work.kpi_survey b on a.metric=b.metric;
quit;
data _null_;
 set work.synthetic_survey_check;
 if missing(share) or missing(real_share) or absolute_gap>0.01 then do;
  put 'ERROR: SYNTHETIC survey rate missing or outside 1 percentage point.'; abort cancel;
 end;
run;
data _null_;
 put 'NOTE: SYNTHETIC survey checks PASS: all four shares within 1 percentage point.';
run;
