import React from "react";
import { sendClientError } from "../services/errorService";

export default class ErrorBoundary extends React.Component {
  constructor(props) {
    super(props);
    this.state = { hasError: false };
  }
  componentDidCatch(error, info) {
    this.setState({ hasError: true });
    console.error("Component error:", error, info);
    sendClientError({ error: error.message, stack: error.stack, info });
  }
  render() {
    if (this.state.hasError) {
      return (
        <div className="p-6 bg-red-50 rounded">
          <h3 className="text-lg font-bold">Something went wrong</h3>
          <p>We've logged the problem. Please try again later.</p>
        </div>
      );
    }
    return this.props.children;
  }
}
