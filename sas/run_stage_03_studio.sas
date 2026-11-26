/* Stage 3 combined runner: reruns prerequisites 01-04, then 05-07.
Upload the workbook to your SAS home folder using its original spaced filename.
The five-million-row section is SYNTHETIC and may require substantial WORK space. */
/* Stage 1 only. Regional-bank application is a fictional scenario.
   Requires SAS with XLSX import support. Set project_root to the repository
   directory accessible to SAS. Raw data and WORK tables must not be committed. */
%let project_root=/home/your_sas_user_id;   /* change before running */
%let raw_file=&project_root./credit card project.xlsx;
options validvarname=v7;

%macro import_quality;
 %if not %sysfunc(fileexist(%superq(raw_file))) %then %do;
  %put ERROR: Workbook missing. Set project_root to the SAS-accessible repository path.;
  %abort cancel;
 %end;

 proc import datafile="&raw_file" out=work.card_source dbms=xlsx replace;
  sheet='cred_card'; getnames=yes;
 run;
 %if &syserr > 4 %then %do;
  %put ERROR: XLSX import failed.;
  %abort cancel;
 %end;

 data work.card;
  set work.card_source;
  age_missing_flag=missing(age);
  age_over100_flag=(not missing(age) and age>100);
  age_quality_flag=max(age_missing_flag,age_over100_flag);
  age_for_stats=age;
  if age_quality_flag then age_for_stats=.;
  label age_quality_flag='Missing age or age greater than 100'
        age_for_stats='Age excluding flagged values for age statistics only';
 run;

 proc sql noprint;
  select count(*) into :source_columns trimmed
  from dictionary.columns where libname='WORK' and memname='CARD_SOURCE';
  create table work.quality_summary as
  select count(*) as row_count,
   &source_columns as source_variables,
   count(distinct resp_id) as unique_resp_id,
   sum(missing(resp_id)) as missing_resp_id,
   count(resp_id)-count(distinct resp_id) as duplicate_resp_id_rows,
   sum(age_missing_flag) as missing_ages,
   sum(age_over100_flag) as ages_over_100,
   sum(age_quality_flag) as flagged_ages,
   count(age_for_stats) as valid_ages_for_statistics,
   sum(chosedom=1) as overall_chosedom_count,
   sum(missing(chosedom)) as missing_chosedom,
   sum(not missing(chosedom) and chosedom not in (0,1)) as invalid_nonmissing_chosedom
  from work.card;
 quit;

 data _null_;
  set work.quality_summary;
  if row_count ne 1603 or source_variables ne 68 or unique_resp_id ne 1603
   or missing_resp_id ne 0 or duplicate_resp_id_rows ne 0
   or missing_ages ne 3 or ages_over_100 ne 1 or flagged_ages ne 4
   or valid_ages_for_statistics ne 1599 or overall_chosedom_count ne 783
   or missing_chosedom ne 0 or invalid_nonmissing_chosedom ne 0 then do;
    put 'ERROR: Stage 1 source checks differ from expected values.';
    abort cancel;
  end;
  put 'NOTE: Stage 1 source checks PASS.';
 run;

 title 'Stage 1 source quality summary';
 proc print data=work.quality_summary noobs; run;
 title 'Age statistics excluding flagged ages; all rows retained';
 proc means data=work.card n nmiss mean std min median max;
  var age_for_stats;
 run;
 title;
%mend;
%import_quality;


/* Run 01_import_quality.sas first, in the same SAS session.
   Regional-bank application is fictional. Retain every respondent. */
%macro choice_rate(by=, out=);
 proc sql;
  create table &out as
  select &by,
   count(*) as respondents,
   sum(chosedom=1) as chose_best,
   calculated chose_best / calculated respondents as choice_rate format=percent8.1
  from work.card
  group by &by
  order by &by;
 quit;
%mend choice_rate;

%choice_rate(by=%str(video, tagline), out=work.kpi_treatment);
%choice_rate(by=male, out=work.kpi_sex);
%choice_rate(by=hh_inc, out=work.kpi_income);
%choice_rate(by=havecard, out=work.kpi_havecard);
%choice_rate(by=highest_ed, out=work.kpi_education);

title 'Correct choice by video and tagline';
proc print data=work.kpi_treatment noobs; run;
title 'Correct choice by sex: male=0 female, male=1 male';
proc print data=work.kpi_sex noobs; run;
title 'Correct choice by household income';
proc print data=work.kpi_income noobs; run;
title 'Correct choice by card holding';
proc print data=work.kpi_havecard noobs; run;
title 'Correct choice by education';
proc print data=work.kpi_education noobs; run;
title;


/* Run 01 and 02 first. Compare exact counts, never rounded rates. */
%macro reconcile_all;
 %local source_n source_best;
 proc sql noprint;
  select count(*), sum(chosedom=1)
   into :source_n trimmed, :source_best trimmed
  from work.card;
 quit;
 data _null_;
  if &source_n ne 1603 or &source_best ne 783 then do;
   put 'ERROR: Source totals differ from 783 best choices among 1603 respondents.';
   abort cancel;
  end;
 run;
 %reconcile_one(ds=work.kpi_treatment);
 %reconcile_one(ds=work.kpi_sex);
 %reconcile_one(ds=work.kpi_income);
 %reconcile_one(ds=work.kpi_havecard);
 %reconcile_one(ds=work.kpi_education);
 data _null_;
  put 'NOTE: Reconciled. 783 of 1603 respondents chose the best card.';
 run;
%mend reconcile_all;

%macro reconcile_one(ds=);
 %local kpi_n kpi_best;
 %if not %sysfunc(exist(&ds)) %then %do;
  %put ERROR: Required KPI table &ds does not exist.;
  %abort cancel;
 %end;
 proc sql noprint;
  select sum(respondents), sum(chose_best)
   into :kpi_n trimmed, :kpi_best trimmed
  from &ds;
 quit;
 data _null_;
  if &kpi_n ne &source_n or &kpi_best ne &source_best then do;
   put "ERROR: KPI totals do not reconcile for &ds..";
   abort cancel;
  end;
 run;
%mend reconcile_one;

%reconcile_all;


/* Run 01-03 first. Regional-bank application is fictional.
   Pearson Chi-Square is the comparison statistic, not continuity-adjusted chi-square.
   PROC FREQ and LOGISTIC exclude missing model fields by default. */
title 'Pearson chi-square: video and correct choice';
proc freq data=work.card;
 tables video*chosedom / chisq;
run;
title 'Pearson chi-square: tagline and correct choice';
proc freq data=work.card;
 tables tagline*chosedom / chisq;
run;
title 'Pearson chi-square: income and correct choice';
proc freq data=work.card;
 tables hh_inc*chosedom / chisq;
run;
title 'Correct-choice logistic model with interaction';
proc logistic data=work.card;
 class video(ref='Baseline') tagline(ref='No taglines') / param=ref;
 model chosedom(event="1") = video tagline video*tagline;
run;
title;

/* Card holding is not randomized: report association, never causation. */
title 'Association only: card holding and correct choice';
proc freq data=work.card;
 tables havecard*chosedom / chisq;
run;
title;


/* Stage 3: run 01-03 first. All respondents retained. */
proc sql;
 create table work.survey_counts as
 select count(*) as all_respondents,
  sum(not missing(easy_choice) and easy_choice<=2) as low_easy_n,
  sum(not missing(confidence) and confidence<=2) as low_conf_n,
  sum(not missing(easy_choice) and easy_choice<=2 and
      not missing(confidence) and confidence<=2) as both_low_n,
  sum(confidence=4) as neutral_conf_n,
  sum(not missing(easy_choice) and easy_choice>=5 and confidence=4) as high_easy_neutral_n
 from work.card;
quit;
data work.kpi_survey;
 set work.survey_counts;
 length metric $40;
 metric='both_low_all'; numerator=both_low_n; denominator=all_respondents; link rate; output;
 metric='low_conf_given_low_easy'; numerator=both_low_n; denominator=low_easy_n; link rate; output;
 metric='low_easy_given_low_conf'; numerator=both_low_n; denominator=low_conf_n; link rate; output;
 metric='high_easy_given_neutral_conf'; numerator=high_easy_neutral_n; denominator=neutral_conf_n; link rate; output;
 keep metric numerator denominator share;
 format share percent8.1;
 stop;
 rate:
  share=.;
  if denominator>0 then share=numerator/denominator;
 return;
run;
/* Exact numerator/denominator checks establish the requested rounded shares. */
data _null_;
 set work.survey_counts;
 if all_respondents ne 1603 or low_easy_n ne 419 or low_conf_n ne 140
  or both_low_n ne 128 or neutral_conf_n ne 226 or high_easy_neutral_n ne 23 then do;
  put 'ERROR: Survey counts differ from expected values.'; abort cancel;
 end;
 put 'NOTE: Survey checks PASS: 128/1603, 128/419, 128/140, 23/226.';
run;
title 'Survey shares with explicit denominators';
proc print data=work.kpi_survey noobs; run;
title;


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


/* Export aggregate tables only. Never export WORK.CARD or SYNTHETIC_CARDS.
   project_root must be set by the runner. Creates outputs/ if absent. */
%macro export_aggregates;
 %local output_dir;
 %let output_dir=&project_root./outputs;
 options dlcreatedir;
 libname aggout "&output_dir";
 libname aggout clear;
 options nodlcreatedir;
 %export_one(ds=work.quality_summary,name=quality_summary);
 %export_one(ds=work.kpi_treatment,name=kpi_treatment);
 %export_one(ds=work.kpi_sex,name=kpi_sex);
 %export_one(ds=work.kpi_income,name=kpi_income);
 %export_one(ds=work.kpi_havecard,name=kpi_havecard);
 %export_one(ds=work.kpi_education,name=kpi_education);
 %export_one(ds=work.kpi_overall,name=kpi_overall);
 %export_one(ds=work.kpi_survey,name=kpi_survey);
 %export_one(ds=work.synthetic_overall_check,name=synthetic_overall_check);
 %export_one(ds=work.synthetic_hash_check,name=synthetic_treatment_check);
 %export_one(ds=work.synthetic_check_sex,name=synthetic_sex_check);
 %export_one(ds=work.synthetic_check_income,name=synthetic_income_check);
 %export_one(ds=work.synthetic_check_havecard,name=synthetic_havecard_check);
 %export_one(ds=work.synthetic_check_education,name=synthetic_education_check);
 %export_one(ds=work.synthetic_survey_check,name=synthetic_survey_check);
%mend;
%macro export_one(ds=,name=);
 %if not %sysfunc(exist(&ds)) %then %do;
  %put ERROR: Aggregate table &ds missing. Run prerequisite programs.; %abort cancel;
 %end;
 /* Remove display formats so Power BI receives numeric fractions, not percent text. */
 data work.export_aggregate;
  set &ds;
  format _numeric_ best32.;
 run;
 proc export data=work.export_aggregate outfile="&output_dir./&name..csv" dbms=csv replace;
 run;
 %if &syserr>4 %then %do;
  %put ERROR: Aggregate export failed for &name..; %abort cancel;
 %end;
%mend;
proc sql;
 create table work.kpi_overall as
 select count(*) as respondents, sum(chosedom=1) as chose_best,
  mean(chosedom=1) as choice_rate, sum(havecard=1) as card_holders,
  mean(havecard=1) as card_holding_rate from work.card;
quit;
%export_aggregates;


