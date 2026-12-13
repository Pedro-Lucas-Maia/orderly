package bti.pds.dinner.stock.domain.exception;

import bti.pds.dinner.common.exception.BusinessRuleException;
import bti.pds.dinner.common.exception.ErrorCategory;

public class LotAllocationPolicyException extends BusinessRuleException {
    public LotAllocationPolicyException(String message) {
        super("Lot allocation policy violation", message, ErrorCategory.UNPROCESSABLE);
    }
}
