import { LightningElement, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getRecentAccounts from '@salesforce/apex/RecentAccountsController.getRecentAccounts';

const COLUMNS = [
    { label: 'Account Name', fieldName: 'Name', type: 'text' },
    { label: 'Industry',     fieldName: 'Industry', type: 'text' },
    { label: 'Phone',        fieldName: 'Phone', type: 'phone' },
    { label: 'Billing City', fieldName: 'BillingCity', type: 'text' },
    { label: 'Owner',        fieldName: 'ownerName', type: 'text' },
    { label: 'Created Date', fieldName: 'CreatedDate', type: 'date' }
];

export default class LatestAccounts extends LightningElement {
    columns = COLUMNS;
    accounts;
    error;

    @wire(getRecentAccounts)
    wiredAccounts({ data, error }) {
        if (data) {
            this.accounts = data.map(acc => ({
                ...acc,
                ownerName: acc.Owner ? acc.Owner.Name : ''
            }));
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.accounts = undefined;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error loading accounts',
                    message: error.body?.message ?? 'Unknown error',
                    variant: 'error'
                })
            );
        }
    }

    get isLoading() {
        return !this.accounts && !this.error;
    }
}
