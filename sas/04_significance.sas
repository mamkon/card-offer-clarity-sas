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
