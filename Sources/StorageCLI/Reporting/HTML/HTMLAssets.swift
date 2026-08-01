/// Static offline assets embedded directly into every HTML report.
enum HTMLAssets {
    static let searchScript = #"""
        (() => {
          const search = document.querySelector('#report-search');
          const status = document.querySelector('#search-status');
          const searchable = Array.from(document.querySelectorAll('[data-searchable]'));
          const applications = Array.from(document.querySelectorAll('details.application'));
          const expand = document.querySelector('#expand-applications');
          const collapse = document.querySelector('#collapse-applications');

          const updateSearch = () => {
            const query = search.value.trim().toLocaleLowerCase('en-US');
            let visible = 0;

            searchable.forEach((element) => {
              const matches = query.length === 0 || element.dataset.searchable.includes(query);
              element.hidden = !matches;
              if (matches) {
                visible += 1;
                if (query.length > 0 && element.matches('details')) {
                  element.open = true;
                }
              }
            });

            status.textContent = query.length === 0
              ? 'Showing the complete report.'
              : `Showing ${visible} matching report entries.`;
          };

          search.addEventListener('input', updateSearch);
          expand.addEventListener('click', () => applications.forEach((item) => { item.open = true; }));
          collapse.addEventListener('click', () => applications.forEach((item) => { item.open = false; }));
        })();
        """#
}
