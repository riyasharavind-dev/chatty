"""
web_search.py

Placeholder module for future internet-search capability.

Later, this will retrieve information from the web and hand it to
PromptBuilder as `web_context`. For now it does nothing and returns
None, gated behind Config.ENABLE_WEB_SEARCH.
"""

from framework.config import Config


class WebSearch:
    """
    Placeholder web search provider. Intentionally inert until the
    feature is implemented.
    """

    def search(self, query: str) -> str:
        """
        Args:
            query: the user query to search for.

        Returns:
            None for now. In the future, a string of search results
            formatted for inclusion in a prompt.
        """
        if not Config.ENABLE_WEB_SEARCH:
            return None

        # TODO: implement real web search integration here.
        return None

