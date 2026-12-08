/// The issue Operation of the evaluation run (EVAL-01, 06-CONTEXT D-24): the real
/// BasketRisk.Issue.Operation, writing and resetting only issues of its own uid prefix. Nothing else
/// changes. It lives outside BasketRisk.Test because every class there is run as a test case.
Class BasketRisk.TestSupport.EvalOperation Extends BasketRisk.Issue.Operation
{

/// Every evaluation issue uid starts with this prefix; the reset deletes only those.
Parameter UIDPREFIX = "BasketRisk-test-eval-";

/// Value of the issue field source.
Parameter SOURCE = "BasketRisk-eval";

}
