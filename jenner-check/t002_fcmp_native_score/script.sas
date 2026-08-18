/* Adapted from final_sas.sas. The original Score_Python() FCMP function
   hands its ten HMEQ fields off to script.py's score_predictions(),
   which loads a pre-trained sklearn DecisionTreeClassifier (hmeq_model.sav)
   and returns a 0/1 prediction — a live Python interpreter is not
   something a hosted SAS run can reach, so it cannot be exercised here.
   This bundle keeps the same FCMP-function-called-from-a-DATA-step shape,
   the same ten arguments in the same order, and the same work._excelexport
   -> work.hmeq_scored flow, but swaps the function body for a small
   SAS-native delinquency rule over the same fields, so the call actually
   returns a value and the DATA step's logic can be checked. Data is the
   same 10-row sample of the repo's Risk Dataset.xlsx (HMEQ) used in
   t001. */

proc fcmp outlib=work.fcmp.pyfuncs;
	function Score_Native(CLAGE, CLNO, DEBTINC, DELINQ, DEROG, LOAN, MORTDUE, NINQ, VALUE, YOJ);
		/* simple deterministic stand-in for the sklearn model: flag as
		   "bad" (1) if the applicant has any delinquencies/derogatory
		   marks or debt-to-income above 40, else "good" (0) */
		if DELINQ > 0 or DEROG > 0 or DEBTINC > 40 then
			MyFCMPResult = 1;
		else
			MyFCMPResult = 0;
		return(MyFCMPResult);
	endsub;
run;

options cmplib=work.fcmp;

data work._excelexport;
	input id bad clage clno debtinc delinq derog loan mortdue ninq value yoj job $ reason $;
	datalines;
101 1 94.366666667 9 34.818261819 0 0 1100 25860 1 39025 10.5 Other HomeImp
201 1 121.83333333 14 34.818261819 2 0 1300 70053 0 68400 7 Other HomeImp
301 1 149.46666667 10 34.818261819 0 0 1500 13500 1 16700 4 Other HomeImp
401 1 173.46666667 20 34.818261819 0 0 1500 65019 1 89235.5 7 Other DebtCon
501 0 93.333333333 14 34.818261819 0 0 1700 97800 0 112000 3 Office HomeImp
601 1 101.46600191 8 37.113613558 0 0 1700 30548 1 40320 9 Other HomeImp
701 1 77.1 17 34.818261819 2 3 1800 48649 1 57037 5 Other HomeImp
801 1 88.766029879 8 36.884894093 0 0 1800 28502 0 43034 11 Other HomeImp
901 1 216.93333333 12 34.818261819 2 0 2000 32700 1 46740 3 Other HomeImp
1001 1 115.8 13 34.818261819 0 0 2000 65019 0 62250 16 Sales HomeImp
;
run;

data work.hmeq_scored;
	set work._excelexport;
	scored_bad = Score_Native(CLAGE, CLNO, DEBTINC, DELINQ, DEROG, LOAN, MORTDUE, NINQ, VALUE, YOJ);
	put scored_bad=;
run;

proc freq data=work.hmeq_scored;
	tables bad*scored_bad / nocol norow nopercent;
run;

proc print data=work.hmeq_scored;
run;
