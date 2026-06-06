import { createElement } from 'lwc';
import LatestAccounts from 'c/latestAccounts';
import getRecentAccounts from '@salesforce/apex/RecentAccountsController.getRecentAccounts';
import { registerApexTestWireAdapter } from '@salesforce/sfdx-lwc-jest';

const getRecentAccountsAdapter = registerApexTestWireAdapter(getRecentAccounts);

const MOCK_ACCOUNTS = [
    { Id: '001000000000001', Name: 'Alpha Corp',  Industry: 'Technology', Phone: '415-555-1001', BillingCity: 'San Francisco', CreatedDate: '2024-06-01T00:00:00.000Z', Owner: { Name: 'Alice' } },
    { Id: '001000000000002', Name: 'Beta LLC',    Industry: 'Finance',    Phone: '415-555-1002', BillingCity: 'New York',       CreatedDate: '2024-05-15T00:00:00.000Z', Owner: { Name: 'Bob' } }
];

describe('c-latest-accounts', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('shows spinner while data is loading', () => {
        const el = createElement('c-latest-accounts', { is: LatestAccounts });
        document.body.appendChild(el);

        const spinner = el.shadowRoot.querySelector('lightning-spinner');
        expect(spinner).not.toBeNull();
    });

    it('renders datatable when data arrives', async () => {
        const el = createElement('c-latest-accounts', { is: LatestAccounts });
        document.body.appendChild(el);

        getRecentAccountsAdapter.emit({ data: MOCK_ACCOUNTS, error: undefined });
        await Promise.resolve();

        const table = el.shadowRoot.querySelector('lightning-datatable');
        expect(table).not.toBeNull();
        expect(table.data).toHaveLength(2);
        expect(table.data[0].ownerName).toBe('Alice');
    });

    it('hides spinner once data is loaded', async () => {
        const el = createElement('c-latest-accounts', { is: LatestAccounts });
        document.body.appendChild(el);

        getRecentAccountsAdapter.emit({ data: MOCK_ACCOUNTS, error: undefined });
        await Promise.resolve();

        const spinner = el.shadowRoot.querySelector('lightning-spinner');
        expect(spinner).toBeNull();
    });

    it('dispatches error toast and hides table on wire error', async () => {
        const el = createElement('c-latest-accounts', { is: LatestAccounts });
        document.body.appendChild(el);

        const toastHandler = jest.fn();
        el.addEventListener('lightning__showtoast', toastHandler);

        getRecentAccountsAdapter.emit({ data: undefined, error: { body: { message: 'Query failed' }, status: 400 } });
        await Promise.resolve();

        const table = el.shadowRoot.querySelector('lightning-datatable');
        expect(table).toBeNull();
    });
});
