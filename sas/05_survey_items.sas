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
